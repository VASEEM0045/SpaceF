import Foundation

/// Safe, off-main-thread filesystem mutations with critical-path guards.
actor FileOperationsService {
    private let fileManager = FileManager.default

    /// Permanently deletes items, skipping and reporting any protected system paths.
    func deletePermanently(_ items: [StorageItem]) -> FileOperationReport {
        var succeeded = 0
        var freedBytes: Int64 = 0
        var failed: [(path: String, reason: String)] = []
        var blocked: [(path: String, reason: String)] = []

        for item in items {
            if let reason = PathSafety.deletionBlockReason(for: item.path) {
                blocked.append((path: item.path, reason: reason))
                continue
            }

            do {
                try fileManager.removeItem(atPath: item.path)
                succeeded += 1
                freedBytes += item.sizeBytes
            } catch {
                failed.append((path: item.path, reason: error.localizedDescription))
            }
        }

        return FileOperationReport(
            succeededCount: succeeded,
            failedEntries: failed,
            blockedEntries: blocked,
            freedBytes: freedBytes
        )
    }

    /// Copies or moves selected items into `destinationDirectory`, auto-renaming collisions
    /// instead of silently overwriting user data.
    func transfer(
        _ items: [StorageItem],
        to destinationDirectory: String,
        operation: TransferOperation
    ) -> FileOperationReport {
        let normalizedDest = PathSafety.normalize(destinationDirectory)
        var succeeded = 0
        var failed: [(path: String, reason: String)] = []
        var blocked: [(path: String, reason: String)] = []

        for item in items {
            if operation == .move, let reason = PathSafety.deletionBlockReason(for: item.path) {
                blocked.append((path: item.path, reason: reason))
                continue
            }

            let normalizedSrc = PathSafety.normalize(item.path)
            if item.isDirectory && (normalizedDest == normalizedSrc || normalizedDest.hasPrefix(normalizedSrc + "/")) {
                failed.append((path: item.path, reason: "Cannot \(operation.rawValue.lowercased()) a folder into itself."))
                continue
            }

            let targetPath = uniqueDestinationPath(for: item.name, inside: normalizedDest)
            if operation == .move && PathSafety.parentPath(of: normalizedSrc) == normalizedDest {
                failed.append((path: item.path, reason: "Item is already inside this folder."))
                continue
            }

            do {
                switch operation {
                case .copy:
                    try fileManager.copyItem(atPath: normalizedSrc, toPath: targetPath)
                case .move:
                    try fileManager.moveItem(atPath: normalizedSrc, toPath: targetPath)
                }
                succeeded += 1
            } catch {
                failed.append((path: item.path, reason: error.localizedDescription))
            }
        }

        return FileOperationReport(
            succeededCount: succeeded,
            failedEntries: failed,
            blockedEntries: blocked,
            freedBytes: 0
        )
    }

    private func uniqueDestinationPath(for name: String, inside directory: String) -> String {
        let baseDest = PathSafety.normalize((directory as NSString).appendingPathComponent(name))
        if !fileManager.fileExists(atPath: baseDest) {
            return baseDest
        }

        let nsName = name as NSString
        let ext = nsName.pathExtension
        let stem = ext.isEmpty ? name : nsName.deletingPathExtension

        var index = 1
        while true {
            let candidateName = ext.isEmpty ? "\(stem) (\(index))" : "\(stem) (\(index)).\(ext)"
            let candidatePath = PathSafety.normalize((directory as NSString).appendingPathComponent(candidateName))
            if !fileManager.fileExists(atPath: candidatePath) {
                return candidatePath
            }
            index += 1
        }
    }
}
