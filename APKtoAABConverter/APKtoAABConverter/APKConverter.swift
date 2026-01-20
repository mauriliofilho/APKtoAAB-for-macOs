//
//  APKConverter.swift
//  APKtoAABConverter
//
//  Core conversion logic from APK to AAB
//

import Foundation
import Combine

enum ConversionError: LocalizedError {
    case invalidInput(String)
    case conversionFailed(String)
    case signingFailed(String)
    case toolNotFound(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidInput(let message):
            return "Invalid input: \(message)"
        case .conversionFailed(let message):
            return "Conversion failed: \(message)"
        case .signingFailed(let message):
            return "Signing failed: \(message)"
        case .toolNotFound(let message):
            return "Tool not found: \(message)"
        }
    }
}

enum SigningConfig {
    case debug
    case custom(keystorePath: String, keystorePassword: String, keyAlias: String, keyPassword: String)
}

@MainActor
class APKConverter: ObservableObject {
    @Published var statusMessage = ""
    
    private let fileManager = FileManager.default
    private let signingManager = SigningManager()
    
    // Convert APK to AAB with progress reporting
    func convertAPKtoAAB(
        apkPath: String,
        aabPath: String,
        signingConfig: SigningConfig
    ) async throws -> AsyncStream<Double> {
        
        return AsyncStream { continuation in
            Task {
                do {
                    // Step 1: Validate input (5%)
                    await updateStatus("Validating input files...")
                    continuation.yield(0.05)
                    
                    guard fileManager.fileExists(atPath: apkPath) else {
                        throw ConversionError.invalidInput("APK file not found at path: \(apkPath)")
                    }
                    
                    // Step 2: Create temporary directory (10%)
                    await updateStatus("Creating workspace...")
                    continuation.yield(0.10)
                    
                    let tempDir = try createTemporaryDirectory()
                    defer {
                        try? fileManager.removeItem(atPath: tempDir)
                    }
                    
                    // Step 3: Extract APK (30%)
                    await updateStatus("Extracting APK contents...")
                    continuation.yield(0.30)
                    
                    let extractedDir = tempDir.appendingPathComponent("extracted")
                    try fileManager.createDirectory(atPath: extractedDir, withIntermediateDirectories: true)
                    try await extractAPK(apkPath, to: extractedDir)
                    
                    // Step 4: Prepare Android App Bundle structure (50%)
                    await updateStatus("Preparing AAB structure...")
                    continuation.yield(0.50)
                    
                    let aabDir = tempDir.appendingPathComponent("aab_bundle")
                    try prepareAABStructure(from: extractedDir, to: aabDir)
                    
                    // Step 5: Create base module (65%)
                    await updateStatus("Creating base module...")
                    continuation.yield(0.65)
                    
                    let baseModuleDir = aabDir.appendingPathComponent("base")
                    try createBaseModule(from: extractedDir, to: baseModuleDir)
                    
                    // Step 6: Create BundleConfig.json (70%)
                    await updateStatus("Generating bundle configuration...")
                    continuation.yield(0.70)
                    
                    try createBundleConfig(at: aabDir)
                    
                    // Step 7: Package AAB (80%)
                    await updateStatus("Packaging AAB file...")
                    continuation.yield(0.80)
                    
                    let unsignedAABPath = tempDir.appendingPathComponent("unsigned.aab")
                    try await packageAAB(from: aabDir, to: unsignedAABPath)
                    
                    // Step 8: Sign AAB (95%)
                    await updateStatus("Signing AAB file...")
                    continuation.yield(0.95)
                    
                    switch signingConfig {
                    case .debug:
                        try await signingManager.signWithDebugCertificate(
                            aabPath: unsignedAABPath,
                            outputPath: aabPath
                        )
                    case .custom(let keystorePath, let keystorePassword, let keyAlias, let keyPassword):
                        try await signingManager.signWithCustomKeystore(
                            aabPath: unsignedAABPath,
                            outputPath: aabPath,
                            keystorePath: keystorePath,
                            keystorePassword: keystorePassword,
                            keyAlias: keyAlias,
                            keyPassword: keyPassword
                        )
                    }
                    
                    // Step 9: Complete (100%)
                    await updateStatus("Conversion complete!")
                    continuation.yield(1.0)
                    continuation.finish()
                    
                } catch {
                    await updateStatus("Error: \(error.localizedDescription)")
                    continuation.finish()
                    throw error
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateStatus(_ message: String) async {
        statusMessage = message
    }
    
    private func createTemporaryDirectory() throws -> String {
        let tempDir = fileManager.temporaryDirectory
            .appendingPathComponent("apktoaab_\(UUID().uuidString)")
        
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)
        return tempDir.path
    }
    
    private func extractAPK(_ apkPath: String, to destination: String) async throws {
        // APK is just a ZIP file, extract it
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-q", apkPath, "-d", destination]
        
        try process.run()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            throw ConversionError.conversionFailed("Failed to extract APK")
        }
    }
    
    private func prepareAABStructure(from extractedDir: String, to aabDir: String) throws {
        try fileManager.createDirectory(atPath: aabDir, withIntermediateDirectories: true)
    }
    
    private func createBaseModule(from extractedDir: String, to baseModuleDir: String) throws {
        // Create base module structure
        try fileManager.createDirectory(atPath: baseModuleDir, withIntermediateDirectories: true)
        
        let manifestDir = baseModuleDir.appendingPathComponent("manifest")
        try fileManager.createDirectory(atPath: manifestDir, withIntermediateDirectories: true)
        
        let dexDir = baseModuleDir.appendingPathComponent("dex")
        try fileManager.createDirectory(atPath: dexDir, withIntermediateDirectories: true)
        
        let resDir = baseModuleDir.appendingPathComponent("res")
        try fileManager.createDirectory(atPath: resDir, withIntermediateDirectories: true)
        
        let rootDir = baseModuleDir.appendingPathComponent("root")
        try fileManager.createDirectory(atPath: rootDir, withIntermediateDirectories: true)
        
        // Copy AndroidManifest.xml
        let manifestSource = extractedDir.appendingPathComponent("AndroidManifest.xml")
        let manifestDest = manifestDir.appendingPathComponent("AndroidManifest.xml")
        if fileManager.fileExists(atPath: manifestSource) {
            try fileManager.copyItem(atPath: manifestSource, toPath: manifestDest)
        }
        
        // Copy DEX files
        let contents = try fileManager.contentsOfDirectory(atPath: extractedDir)
        for file in contents where file.hasSuffix(".dex") {
            let source = extractedDir.appendingPathComponent(file)
            let dest = dexDir.appendingPathComponent(file)
            try fileManager.copyItem(atPath: source, toPath: dest)
        }
        
        // Copy resources directory
        let resSource = extractedDir.appendingPathComponent("res")
        if fileManager.fileExists(atPath: resSource) {
            try fileManager.copyDirectory(from: resSource, to: resDir)
        }
        
        // Copy lib directory to root
        let libSource = extractedDir.appendingPathComponent("lib")
        if fileManager.fileExists(atPath: libSource) {
            let libDest = rootDir.appendingPathComponent("lib")
            try fileManager.copyDirectory(from: libSource, to: libDest)
        }
        
        // Copy assets directory to root
        let assetsSource = extractedDir.appendingPathComponent("assets")
        if fileManager.fileExists(atPath: assetsSource) {
            let assetsDest = rootDir.appendingPathComponent("assets")
            try fileManager.copyDirectory(from: assetsSource, to: assetsDest)
        }
        
        // Copy resources.arsc to root
        let resourcesSource = extractedDir.appendingPathComponent("resources.arsc")
        if fileManager.fileExists(atPath: resourcesSource) {
            let resourcesDest = rootDir.appendingPathComponent("resources.arsc")
            try fileManager.copyItem(atPath: resourcesSource, toPath: resourcesDest)
        }
    }
    
    private func createBundleConfig(at aabDir: String) throws {
        let bundleConfig: [String: Any] = [
            "bundletool": [
                "version": "1.15.6"
            ],
            "optimizations": [
                "splitsConfig": [
                    "splitDimension": [
                        [
                            "value": "ABI",
                            "negate": false
                        ],
                        [
                            "value": "SCREEN_DENSITY",
                            "negate": false
                        ],
                        [
                            "value": "LANGUAGE",
                            "negate": false
                        ]
                    ]
                ],
                "uncompressNativeLibraries": [
                    "enabled": true
                ]
            ],
            "compression": [
                "uncompressedGlob": ["**.so", "**.dex"]
            ]
        ]
        
        let configData = try JSONSerialization.data(withJSONObject: bundleConfig, options: .prettyPrinted)
        let configPath = aabDir.appendingPathComponent("BundleConfig.pb.json")
        try configData.write(to: URL(fileURLWithPath: configPath))
    }
    
    private func packageAAB(from aabDir: String, to outputPath: String) async throws {
        // Create a ZIP file from the AAB directory structure
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = ["-r", "-q", outputPath, "."]
        process.currentDirectoryURL = URL(fileURLWithPath: aabDir)
        
        try process.run()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            throw ConversionError.conversionFailed("Failed to package AAB")
        }
    }
}

// MARK: - String Extension
extension String {
    func appendingPathComponent(_ component: String) -> String {
        return (self as NSString).appendingPathComponent(component)
    }
}
