import Foundation

/// Types of files associated with an app
enum FileType: String {
    case application = "Application"
    case cache = "Cache"
    case preference = "Preference"
    case applicationSupport = "Application Support"
    case log = "Log"
    case container = "Container"
    case savedState = "Saved State"
    case other = "Other"
}

/// Represents a file or directory associated with an app
struct FileItem: Identifiable, Hashable, Sendable {
    let id: UUID
    let path: URL
    let size: Int64
    let type: FileType
    let isDirectory: Bool

    init(path: URL, size: Int64, type: FileType, isDirectory: Bool = false) {
        self.id = UUID()
        self.path = path
        self.size = size
        self.type = type
        self.isDirectory = isDirectory
    }

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: FileItem, rhs: FileItem) -> Bool {
        lhs.id == rhs.id
    }
}
