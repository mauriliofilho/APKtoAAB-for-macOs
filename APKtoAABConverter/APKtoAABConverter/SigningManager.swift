//
//  SigningManager.swift
//  APKtoAABConverter
//
//  Handles AAB signing with debug or custom certificates
//

import Foundation
import Security

class SigningManager {
    private let fileManager = FileManager.default
    
    // Sign AAB with Android debug certificate
    func signWithDebugCertificate(aabPath: String, outputPath: String) async throws {
        // Check if Android SDK is available
        let debugKeystorePath = getDebugKeystorePath()
        
        if fileManager.fileExists(atPath: debugKeystorePath) {
            // Use existing debug keystore
            try await signWithJarsigner(
                aabPath: aabPath,
                outputPath: outputPath,
                keystorePath: debugKeystorePath,
                keystorePassword: "android",
                keyAlias: "androiddebugkey",
                keyPassword: "android"
            )
        } else {
            // Generate debug keystore if it doesn't exist
            try await generateDebugKeystore(at: debugKeystorePath)
            try await signWithJarsigner(
                aabPath: aabPath,
                outputPath: outputPath,
                keystorePath: debugKeystorePath,
                keystorePassword: "android",
                keyAlias: "androiddebugkey",
                keyPassword: "android"
            )
        }
    }
    
    // Sign AAB with custom keystore
    func signWithCustomKeystore(
        aabPath: String,
        outputPath: String,
        keystorePath: String,
        keystorePassword: String,
        keyAlias: String,
        keyPassword: String
    ) async throws {
        guard fileManager.fileExists(atPath: keystorePath) else {
            throw ConversionError.signingFailed("Keystore file not found: \(keystorePath)")
        }
        
        try await signWithJarsigner(
            aabPath: aabPath,
            outputPath: outputPath,
            keystorePath: keystorePath,
            keystorePassword: keystorePassword,
            keyAlias: keyAlias,
            keyPassword: keyPassword
        )
    }
    
    // MARK: - Private Methods
    
    private func getDebugKeystorePath() -> String {
        let homeDir = fileManager.homeDirectoryForCurrentUser.path
        return "\(homeDir)/.android/debug.keystore"
    }
    
    private func generateDebugKeystore(at path: String) async throws {
        // Create .android directory if it doesn't exist
        let androidDir = (path as NSString).deletingLastPathComponent
        if !fileManager.fileExists(atPath: androidDir) {
            try fileManager.createDirectory(atPath: androidDir, withIntermediateDirectories: true)
        }
        
        // Check for keytool
        guard let keytoolPath = findKeytool() else {
            throw ConversionError.toolNotFound(
                "keytool not found. Please install Java JDK.\n\n" +
                "You can install it via Homebrew:\nbrew install openjdk"
            )
        }
        
        // Generate debug keystore using keytool
        let process = Process()
        process.executableURL = URL(fileURLWithPath: keytoolPath)
        process.arguments = [
            "-genkeypair",
            "-v",
            "-keystore", path,
            "-storepass", "android",
            "-alias", "androiddebugkey",
            "-keypass", "android",
            "-keyalg", "RSA",
            "-keysize", "2048",
            "-validity", "10000",
            "-dname", "CN=Android Debug,O=Android,C=US"
        ]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        try process.run()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ConversionError.signingFailed("Failed to generate debug keystore: \(output)")
        }
    }
    
    private func signWithJarsigner(
        aabPath: String,
        outputPath: String,
        keystorePath: String,
        keystorePassword: String,
        keyAlias: String,
        keyPassword: String
    ) async throws {
        
        guard let jarsignerPath = findJarsigner() else {
            throw ConversionError.toolNotFound(
                "jarsigner not found. Please install Java JDK.\n\n" +
                "You can install it via Homebrew:\nbrew install openjdk"
            )
        }
        
        // Copy unsigned AAB to output location first
        try fileManager.copyItem(atPath: aabPath, toPath: outputPath)
        
        // Sign the AAB file
        let process = Process()
        process.executableURL = URL(fileURLWithPath: jarsignerPath)
        process.arguments = [
            "-verbose",
            "-sigalg", "SHA256withRSA",
            "-digestalg", "SHA-256",
            "-keystore", keystorePath,
            "-storepass", keystorePassword,
            "-keypass", keyPassword,
            outputPath,
            keyAlias
        ]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        try process.run()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ConversionError.signingFailed("Failed to sign AAB: \(output)")
        }
        
        // Verify the signature
        try await verifySignature(aabPath: outputPath, keystorePath: keystorePath, keystorePassword: keystorePassword)
    }
    
    private func verifySignature(aabPath: String, keystorePath: String, keystorePassword: String) async throws {
        guard let jarsignerPath = findJarsigner() else {
            throw ConversionError.toolNotFound("jarsigner not found")
        }
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: jarsignerPath)
        process.arguments = [
            "-verify",
            "-verbose",
            "-keystore", keystorePath,
            "-storepass", keystorePassword,
            aabPath
        ]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        try process.run()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ConversionError.signingFailed("AAB signature verification failed: \(output)")
        }
    }
    
    // Find jarsigner executable
    private func findJarsigner() -> String? {
        // Check common locations
        let possiblePaths = [
            "/usr/bin/jarsigner",
            "/opt/homebrew/bin/jarsigner",
            "/usr/local/bin/jarsigner",
        ]
        
        for path in possiblePaths {
            if fileManager.fileExists(atPath: path) {
                return path
            }
        }
        
        // Try to find via which command
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = ["jarsigner"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        try? process.run()
        process.waitUntilExit()
        
        if process.terminationStatus == 0 {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !path.isEmpty {
                return path
            }
        }
        
        // Try to find JAVA_HOME
        if let javaHome = ProcessInfo.processInfo.environment["JAVA_HOME"] {
            let path = "\(javaHome)/bin/jarsigner"
            if fileManager.fileExists(atPath: path) {
                return path
            }
        }
        
        return nil
    }
    
    // Find keytool executable
    private func findKeytool() -> String? {
        let possiblePaths = [
            "/usr/bin/keytool",
            "/opt/homebrew/bin/keytool",
            "/usr/local/bin/keytool",
        ]
        
        for path in possiblePaths {
            if fileManager.fileExists(atPath: path) {
                return path
            }
        }
        
        // Try which command
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = ["keytool"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        try? process.run()
        process.waitUntilExit()
        
        if process.terminationStatus == 0 {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !path.isEmpty {
                return path
            }
        }
        
        // Try JAVA_HOME
        if let javaHome = ProcessInfo.processInfo.environment["JAVA_HOME"] {
            let path = "\(javaHome)/bin/keytool"
            if fileManager.fileExists(atPath: path) {
                return path
            }
        }
        
        return nil
    }
}
