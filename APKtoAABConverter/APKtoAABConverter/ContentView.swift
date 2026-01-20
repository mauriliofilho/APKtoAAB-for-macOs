//
//  ContentView.swift
//  APKtoAABConverter
//
//  Created on 2025
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var converter = APKConverter()
    @State private var selectedAPKPath: String?
    @State private var selectedAABPath: String?
    @State private var useDebugCertificate = true
    @State private var customKeystorePath: String?
    @State private var keystorePassword = ""
    @State private var keyAlias = ""
    @State private var keyPassword = ""
    @State private var isConverting = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var conversionProgress: Double = 0.0
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 32))
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("APK to AAB Converter")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("Convert Android APK files to AAB bundles")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Input Section
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "doc.fill")
                                    .foregroundStyle(.blue)
                                Text("Input APK File")
                                    .font(.headline)
                            }
                            
                            HStack {
                                if let path = selectedAPKPath {
                                    Text(URL(fileURLWithPath: path).lastPathComponent)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                        .foregroundStyle(.primary)
                                } else {
                                    Text("No file selected")
                                        .foregroundStyle(.secondary)
                                }
                                
                                Spacer()
                                
                                Button(action: selectAPKFile) {
                                    Label("Select APK", systemImage: "folder")
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            
                            if selectedAPKPath != nil {
                                Text("✓ APK file selected")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                        .padding()
                    }
                    
                    // Output Section
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "archivebox.fill")
                                    .foregroundStyle(.green)
                                Text("Output AAB File")
                                    .font(.headline)
                            }
                            
                            HStack {
                                if let path = selectedAABPath {
                                    Text(URL(fileURLWithPath: path).lastPathComponent)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                        .foregroundStyle(.primary)
                                } else {
                                    Text("No location selected")
                                        .foregroundStyle(.secondary)
                                }
                                
                                Spacer()
                                
                                Button(action: selectAABOutputPath) {
                                    Label("Choose Location", systemImage: "folder")
                                }
                                .buttonStyle(.bordered)
                            }
                            
                            if selectedAABPath != nil {
                                Text("✓ Output location set")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                        .padding()
                    }
                    
                    // Signing Options
                    GroupBox {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(.orange)
                                Text("Signing Options")
                                    .font(.headline)
                            }
                            
                            Picker("Certificate Type:", selection: $useDebugCertificate) {
                                Text("Debug Certificate (Android Default)").tag(true)
                                Text("Custom Keystore").tag(false)
                            }
                            .pickerStyle(.radioGroup)
                            
                            if !useDebugCertificate {
                                Divider()
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    // Keystore File
                                    HStack {
                                        Text("Keystore File:")
                                            .frame(width: 120, alignment: .trailing)
                                        
                                        if let path = customKeystorePath {
                                            Text(URL(fileURLWithPath: path).lastPathComponent)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                        } else {
                                            Text("Not selected")
                                                .foregroundStyle(.secondary)
                                        }
                                        
                                        Spacer()
                                        
                                        Button("Select") {
                                            selectKeystoreFile()
                                        }
                                    }
                                    
                                    // Keystore Password
                                    HStack {
                                        Text("Keystore Password:")
                                            .frame(width: 120, alignment: .trailing)
                                        SecureField("Password", text: $keystorePassword)
                                            .textFieldStyle(.roundedBorder)
                                    }
                                    
                                    // Key Alias
                                    HStack {
                                        Text("Key Alias:")
                                            .frame(width: 120, alignment: .trailing)
                                        TextField("Alias", text: $keyAlias)
                                            .textFieldStyle(.roundedBorder)
                                    }
                                    
                                    // Key Password
                                    HStack {
                                        Text("Key Password:")
                                            .frame(width: 120, alignment: .trailing)
                                        SecureField("Password", text: $keyPassword)
                                            .textFieldStyle(.roundedBorder)
                                    }
                                }
                                .padding(.top, 8)
                            }
                        }
                        .padding()
                    }
                    
                    // Progress
                    if isConverting {
                        GroupBox {
                            VStack(spacing: 12) {
                                HStack {
                                    ProgressView(value: conversionProgress, total: 1.0)
                                        .progressViewStyle(.linear)
                                    Text("\(Int(conversionProgress * 100))%")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 40)
                                }
                                
                                Text(converter.statusMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                        }
                    }
                }
                .padding()
            }
            
            Divider()
            
            // Action Buttons
            HStack(spacing: 12) {
                Button("Clear All") {
                    clearAll()
                }
                .buttonStyle(.bordered)
                .disabled(isConverting)
                
                Spacer()
                
                Button(action: startConversion) {
                    HStack {
                        if isConverting {
                            ProgressView()
                                .controlSize(.small)
                                .padding(.trailing, 4)
                        }
                        Text(isConverting ? "Converting..." : "Convert to AAB")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedAPKPath == nil || selectedAABPath == nil || isConverting || (!useDebugCertificate && (customKeystorePath == nil || keystorePassword.isEmpty || keyAlias.isEmpty || keyPassword.isEmpty)))
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .frame(width: 700, height: 600)
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    // MARK: - Actions
    
    func selectAPKFile() {
        let panel = NSOpenPanel()
        panel.title = "Select APK File"
        panel.allowedContentTypes = [UTType(filenameExtension: "apk")!]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        
        if panel.runModal() == .OK {
            selectedAPKPath = panel.url?.path
        }
    }
    
    func selectAABOutputPath() {
        let panel = NSSavePanel()
        panel.title = "Save AAB File"
        panel.allowedContentTypes = [UTType(filenameExtension: "aab")!]
        panel.nameFieldStringValue = selectedAPKPath?.replacingOccurrences(of: ".apk", with: ".aab").components(separatedBy: "/").last ?? "output.aab"
        
        if panel.runModal() == .OK {
            selectedAABPath = panel.url?.path
        }
    }
    
    func selectKeystoreFile() {
        let panel = NSOpenPanel()
        panel.title = "Select Keystore File"
        panel.allowedContentTypes = [UTType(filenameExtension: "keystore")!, UTType(filenameExtension: "jks")!]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        
        if panel.runModal() == .OK {
            customKeystorePath = panel.url?.path
        }
    }
    
    func clearAll() {
        selectedAPKPath = nil
        selectedAABPath = nil
        customKeystorePath = nil
        keystorePassword = ""
        keyAlias = ""
        keyPassword = ""
        conversionProgress = 0.0
        converter.statusMessage = ""
    }
    
    func startConversion() {
        guard let apkPath = selectedAPKPath,
              let aabPath = selectedAABPath else {
            return
        }
        
        isConverting = true
        conversionProgress = 0.0
        
        Task {
            do {
                let signingConfig: SigningConfig
                
                if useDebugCertificate {
                    signingConfig = .debug
                } else {
                    guard let keystorePath = customKeystorePath else {
                        throw ConversionError.invalidInput("Keystore file not selected")
                    }
                    signingConfig = .custom(
                        keystorePath: keystorePath,
                        keystorePassword: keystorePassword,
                        keyAlias: keyAlias,
                        keyPassword: keyPassword
                    )
                }
                
                for await progress in try await converter.convertAPKtoAAB(
                    apkPath: apkPath,
                    aabPath: aabPath,
                    signingConfig: signingConfig
                ) {
                    await MainActor.run {
                        conversionProgress = progress
                    }
                }
                
                await MainActor.run {
                    isConverting = false
                    alertTitle = "Success!"
                    alertMessage = "APK successfully converted to AAB.\n\nOutput: \(aabPath)"
                    showAlert = true
                }
                
            } catch {
                await MainActor.run {
                    isConverting = false
                    alertTitle = "Error"
                    alertMessage = error.localizedDescription
                    showAlert = true
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
