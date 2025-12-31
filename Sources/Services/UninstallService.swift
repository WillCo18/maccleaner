import Foundation
import AppKit

/// Service for uninstalling applications and their related files
final class UninstallService: Sendable {
    enum UninstallError: Error {
        case noItemsToDelete
        case partialFailure(successful: Int, failed: Int)
        case permissionDenied
        case unknown(Error)

        var localizedDescription: String {
            switch self {
            case .noItemsToDelete:
                return "No items selected for deletion"
            case .partialFailure(let successful, let failed):
                return "Deleted \(successful) items, but \(failed) items failed"
            case .permissionDenied:
                return "Permission denied. Please grant Full Disk Access in System Settings."
            case .unknown(let error):
                return "Error: \(error.localizedDescription)"
            }
        }
    }

    /// Move files to Trash
    func moveToTrash(_ items: [FileItem]) async throws {
        guard !items.isEmpty else {
            throw UninstallError.noItemsToDelete
        }

        var successCount = 0
        var failureCount = 0

        for item in items {
            do {
                // Use NSWorkspace to move to trash (provides better user experience)
                try await moveItemToTrash(url: item.path)
                successCount += 1
            } catch {
                print("Failed to delete \(item.path.path): \(error)")
                failureCount += 1
            }
        }

        if failureCount > 0 {
            if successCount == 0 {
                throw UninstallError.permissionDenied
            } else {
                throw UninstallError.partialFailure(successful: successCount, failed: failureCount)
            }
        }
    }

    /// Move a single item to trash using NSWorkspace
    private func moveItemToTrash(url: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            DispatchQueue.main.async {
                do {
                    // Try to move to trash using FileManager
                    var trashURL: NSURL?
                    try FileManager.default.trashItem(at: url, resultingItemURL: &trashURL)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Calculate total size of items to be deleted
    func calculateTotalSize(_ items: [FileItem]) -> Int64 {
        items.reduce(0) { $0 + $1.size }
    }

    /// Format size for display
    func formatSize(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
