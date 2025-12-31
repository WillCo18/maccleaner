import Foundation

/// Service for detecting files associated with an application
final class FileDetector: @unchecked Sendable {
    private let fileManager = FileManager.default

    /// Find all files related to an application
    func findRelatedFiles(for app: AppInfo) async -> [FileItem] {
        var files: [FileItem] = []

        // Add the app bundle itself
        let appSize = FileSizeCalculator.calculateSize(at: app.path)
        files.append(FileItem(
            path: app.path,
            size: appSize,
            type: .application,
            isDirectory: true
        ))

        // Search patterns based on app name and bundle ID
        let searchPatterns = buildSearchPatterns(for: app)

        // Search locations
        let homeDir = URL(fileURLWithPath: NSHomeDirectory())
        let searchLocations: [(URL, FileType)] = [
            // User Library
            (homeDir.appendingPathComponent("Library/Application Support"), .applicationSupport),
            (homeDir.appendingPathComponent("Library/Caches"), .cache),
            (homeDir.appendingPathComponent("Library/Preferences"), .preference),
            (homeDir.appendingPathComponent("Library/Logs"), .log),
            (homeDir.appendingPathComponent("Library/Containers"), .container),
            (homeDir.appendingPathComponent("Library/Saved Application State"), .savedState),
            // System Library
            (URL(fileURLWithPath: "/Library/Application Support"), .applicationSupport),
            (URL(fileURLWithPath: "/Library/Caches"), .cache),
            (URL(fileURLWithPath: "/Library/Preferences"), .preference),
            (URL(fileURLWithPath: "/Library/Logs"), .log)
        ]

        // Search each location
        for (location, fileType) in searchLocations {
            let foundFiles = await searchDirectory(location, patterns: searchPatterns, type: fileType)
            files.append(contentsOf: foundFiles)
        }

        return files.sorted { $0.size > $1.size } // Sort by size descending
    }

    /// Build search patterns from app info
    private func buildSearchPatterns(for app: AppInfo) -> [String] {
        var patterns: [String] = []

        // Add app name
        patterns.append(app.name.lowercased())

        // Add bundle identifier components
        if let bundleID = app.bundleIdentifier {
            patterns.append(bundleID.lowercased())

            // Also add reversed domain parts (e.g., "com.apple.Safari" -> "Safari")
            let components = bundleID.split(separator: ".")
            if let appIdentifier = components.last {
                patterns.append(String(appIdentifier).lowercased())
            }
        }

        return patterns
    }

    /// Search a directory for files matching patterns
    private func searchDirectory(_ directory: URL, patterns: [String], type: FileType) async -> [FileItem] {
        guard fileManager.fileExists(atPath: directory.path) else {
            return []
        }

        var items: [FileItem] = []

        do {
            let contents = try fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: []
            )

            for url in contents {
                let fileName = url.lastPathComponent.lowercased()

                // Check if filename matches any pattern
                let matches = patterns.contains { pattern in
                    fileName.contains(pattern)
                }

                if matches {
                    let size = FileSizeCalculator.calculateSize(at: url)
                    let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false

                    items.append(FileItem(
                        path: url,
                        size: size,
                        type: type,
                        isDirectory: isDir
                    ))
                }
            }
        } catch {
            print("Error searching directory \(directory.path): \(error)")
        }

        return items
    }

    /// Analyze a dropped app bundle
    func analyzeApp(at url: URL) async -> (AppInfo?, [FileItem]) {
        guard url.pathExtension == "app" else {
            return (nil, [])
        }

        // Create AppInfo using AppScanner
        let appInfo = await MainActor.run {
            let scanner = AppScanner()
            return scanner.loadAppInfo(from: url)
        }

        guard let appInfo = appInfo else {
            return (nil, [])
        }

        // Find related files
        let files = await findRelatedFiles(for: appInfo)

        return (appInfo, files)
    }
}
