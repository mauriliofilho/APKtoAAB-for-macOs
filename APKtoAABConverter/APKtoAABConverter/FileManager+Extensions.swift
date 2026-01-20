//
//  FileManager+Extensions.swift
//  APKtoAABConverter
//
//  Helper extensions for FileManager
//

import Foundation

extension FileManager {
    
    /// Copy directory recursively
    func copyDirectory(from source: String, to destination: String) throws {
        // Create destination directory
        if !fileExists(atPath: destination) {
            try createDirectory(atPath: destination, withIntermediateDirectories: true)
        }
        
        let contents = try contentsOfDirectory(atPath: source)
        
        for item in contents {
            let sourcePath = (source as NSString).appendingPathComponent(item)
            let destPath = (destination as NSString).appendingPathComponent(item)
            
            var isDirectory: ObjCBool = false
            if fileExists(atPath: sourcePath, isDirectory: &isDirectory) {
                if isDirectory.boolValue {
                    // Recursively copy subdirectory
                    try copyDirectory(from: sourcePath, to: destPath)
                } else {
                    // Copy file
                    if fileExists(atPath: destPath) {
                        try removeItem(atPath: destPath)
                    }
                    try copyItem(atPath: sourcePath, toPath: destPath)
                }
            }
        }
    }
    
    /// Get file size in bytes
    func fileSize(atPath path: String) -> Int64 {
        guard let attributes = try? attributesOfItem(atPath: path) else {
            return 0
        }
        return attributes[.size] as? Int64 ?? 0
    }
    
    /// Check if path is a directory
    func isDirectory(atPath path: String) -> Bool {
        var isDirectory: ObjCBool = false
        guard fileExists(atPath: path, isDirectory: &isDirectory) else {
            return false
        }
        return isDirectory.boolValue
    }
    
    /// Get temporary directory with unique name
    func createUniqueTempDirectory() throws -> URL {
        let tempDir = temporaryDirectory
            .appendingPathComponent("apktoaab_\(UUID().uuidString)")
        
        try createDirectory(at: tempDir, withIntermediateDirectories: true)
        return tempDir
    }
    
    /// Remove item if it exists
    func removeItemIfExists(atPath path: String) throws {
        if fileExists(atPath: path) {
            try removeItem(atPath: path)
        }
    }
    
    /// List all files in directory recursively
    func allFiles(inDirectory directory: String, withExtension ext: String? = nil) throws -> [String] {
        var files: [String] = []
        
        let contents = try contentsOfDirectory(atPath: directory)
        
        for item in contents {
            let itemPath = (directory as NSString).appendingPathComponent(item)
            
            if isDirectory(atPath: itemPath) {
                // Recursively get files from subdirectory
                let subFiles = try allFiles(inDirectory: itemPath, withExtension: ext)
                files.append(contentsOf: subFiles)
            } else {
                // Add file if it matches extension filter
                if let ext = ext {
                    if itemPath.hasSuffix(".\(ext)") {
                        files.append(itemPath)
                    }
                } else {
                    files.append(itemPath)
                }
            }
        }
        
        return files
    }
    
    /// Format file size for display
    func formattedFileSize(atPath path: String) -> String {
        let size = fileSize(atPath: path)
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}
