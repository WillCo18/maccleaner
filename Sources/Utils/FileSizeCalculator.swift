import Foundation

/// Utility for calculating file and directory sizes
enum FileSizeCalculator {
    /// Calculate the size of a file or directory recursively
    static func calculateSize(at url: URL) -> Int64 {
        let fileManager = FileManager.default

        // Check if path exists
        guard fileManager.fileExists(atPath: url.path) else {
            return 0
        }

        // Get file attributes
        guard let attributes = try? fileManager.attributesOfItem(atPath: url.path) else {
            return 0
        }

        // If it's a file, return its size
        if let fileSize = attributes[.size] as? Int64 {
            // Check if it's a directory
            if let fileType = attributes[.type] as? FileAttributeType,
               fileType == .typeDirectory {
                return calculateDirectorySize(at: url)
            } else {
                return fileSize
            }
        }

        return 0
    }

    /// Calculate the total size of a directory recursively
    private static func calculateDirectorySize(at url: URL) -> Int64 {
        let fileManager = FileManager.default
        var totalSize: Int64 = 0

        // Get directory enumerator
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        // Iterate through all files and subdirectories
        for case let fileURL as URL in enumerator {
            guard let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey]),
                  let isDirectory = resourceValues.isDirectory else {
                continue
            }

            // Only add file sizes (directories themselves don't have size)
            if !isDirectory, let fileSize = resourceValues.fileSize {
                totalSize += Int64(fileSize)
            }
        }

        return totalSize
    }
}
