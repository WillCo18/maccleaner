import Foundation
import AppKit

/// Service for scanning and finding installed applications
@MainActor
class AppScanner: ObservableObject {
    @Published var installedApps: [AppInfo] = []
    @Published var isScanning = false

    /// Scan for all installed applications
    func scanForApplications() async {
        isScanning = true
        defer { isScanning = false }

        var apps: [AppInfo] = []
        let fileManager = FileManager.default

        // Common application directories
        let appDirectories = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications")
        ]

        for directory in appDirectories {
            guard fileManager.fileExists(atPath: directory.path) else { continue }

            do {
                let contents = try fileManager.contentsOfDirectory(
                    at: directory,
                    includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles]
                )

                for url in contents {
                    // Only process .app bundles
                    guard url.pathExtension == "app" else { continue }

                    if let appInfo = loadAppInfo(from: url) {
                        apps.append(appInfo)
                    }
                }
            } catch {
                print("Error scanning directory \(directory.path): \(error)")
            }
        }

        // Sort by name
        installedApps = apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Load app information from a .app bundle
    func loadAppInfo(from url: URL) -> AppInfo? {
        let fileManager = FileManager.default

        // Verify it's a directory
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            return nil
        }

        // Get app name
        let appName = url.deletingPathExtension().lastPathComponent

        // Load bundle
        guard let bundle = Bundle(url: url) else {
            // If we can't load the bundle, still create AppInfo with basic info
            return AppInfo(
                name: appName,
                bundleIdentifier: nil,
                path: url,
                icon: NSWorkspace.shared.icon(forFile: url.path),
                version: nil
            )
        }

        // Get bundle identifier
        let bundleID = bundle.bundleIdentifier

        // Get version
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

        // Get app icon
        let icon = NSWorkspace.shared.icon(forFile: url.path)

        return AppInfo(
            name: appName,
            bundleIdentifier: bundleID,
            path: url,
            icon: icon,
            version: version
        )
    }

    /// Search apps by name
    func searchApps(query: String) -> [AppInfo] {
        guard !query.isEmpty else { return installedApps }

        return installedApps.filter { app in
            app.name.localizedCaseInsensitiveContains(query) ||
            (app.bundleIdentifier?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }
}
