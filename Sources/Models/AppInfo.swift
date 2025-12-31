import Foundation
import AppKit

/// Represents an installed macOS application
struct AppInfo: Identifiable, Hashable, @unchecked Sendable {
    let id: UUID
    let name: String
    let bundleIdentifier: String?
    let path: URL
    let icon: NSImage?
    let version: String?

    init(name: String, bundleIdentifier: String?, path: URL, icon: NSImage? = nil, version: String? = nil) {
        self.id = UUID()
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
        self.icon = icon
        self.version = version
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool {
        lhs.id == rhs.id
    }
}
