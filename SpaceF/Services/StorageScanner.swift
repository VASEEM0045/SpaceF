import Darwin
import Foundation

/// High-performance asynchronous storage analyzer backed by POSIX `opendir` / `readdir` / `lstat`
/// with iterative directory traversal (bounded FDs), symlink loop protection,
/// hard-link deduplication by `(dev_t, ino_t)`, and concurrent top-level `TaskGroup` scanning.
actor StorageScanner {
    private struct FileIdentity: Hashable, Sendable {
        let device: dev_t
        let inode: ino_t
    }

    private struct WalkSummary: Sendable {
        var allocatedBytes: Int64 = 0
        var logicalBytes: Int64 = 0
        var fileCount: Int = 0
        var folderCount: Int = 0
        var hadAccessError: Bool = false
    }

    private struct DirectChild: Sendable {
        let name: String
        let path: String
        let statBuf: stat
        let isDirectory: Bool
        let isSymlink: Bool
    }

    private let maxConcurrency = 6

    /// Reads real device storage capacity via `URLResourceValues`.
    func readDeviceStorageStats(for path: String = "/") -> DeviceStorageStats {
        let candidatePaths = [path, "/private/var", NSHomeDirectory(), "/"]
        for candidate in candidatePaths {
            let url = URL(fileURLWithPath: candidate)
            if let values = try? url.resourceValues(forKeys: [
                .volumeTotalCapacityKey,
                .volumeAvailableCapacityForImportantUsageKey,
                .volumeAvailableCapacityKey
            ]),
               let totalRaw = values.volumeTotalCapacity,
               totalRaw > 0 {
                let total = Int64(totalRaw)
                let available = values.volumeAvailableCapacityForImportantUsage
                    ?? Int64(values.volumeAvailableCapacity ?? 0)
                let clampedAvail = min(total, max(0, available))
                let used = max(0, total - clampedAvail)
                return DeviceStorageStats(
                    totalBytes: total,
                    usedBytes: used,
                    availableBytes: clampedAvail
                )
            }
        }
        return .empty
    }

    /// Recursively scans immediate children of `directoryPath` concurrently.
    /// Automatically resolves real app names when browsing iOS container roots.
    func scanDirectory(
        at directoryPath: String,
        totalDeviceBytes: Int64,
        onProgress: @escaping @Sendable (ScanProgress) -> Void
    ) async throws -> [StorageItem] {
        let normalizedDir = PathSafety.normalize(directoryPath)
        let children = try Self.listDirectChildren(of: normalizedDir)
        let totalTop = children.count

        guard totalTop > 0 else {
            return []
        }

        let effectiveTotal = totalDeviceBytes > 0
            ? totalDeviceBytes
            : readDeviceStorageStats(for: normalizedDir).totalBytes
        let resolveApps = AppMetadataResolver.isContainerParentDirectory(normalizedDir)

        onProgress(
            ScanProgress(
                currentEntry: normalizedDir,
                scannedItems: 0,
                completedTopLevel: 0,
                totalTopLevel: totalTop,
                scannedBytes: 0
            )
        )

        var results: [StorageItem] = []
        results.reserveCapacity(totalTop)

        var completedCount = 0
        var totalScannedBytes: Int64 = 0
        var totalEntriesSeen = 0

        try await withThrowingTaskGroup(of: (StorageItem, Int).self) { group in
            var nextIndex = 0

            func enqueueNext() {
                guard nextIndex < totalTop else { return }
                let child = children[nextIndex]
                nextIndex += 1
                group.addTask {
                    try Task.checkCancellation()
                    let appInfo = resolveApps && child.isDirectory
                        ? await AppMetadataResolver.shared.resolveContainer(at: child.path)
                        : nil
                    return try Self.measureChild(
                        child,
                        appInfo: appInfo,
                        totalDeviceBytes: effectiveTotal
                    )
                }
            }

            let initialBatch = min(maxConcurrency, totalTop)
            for _ in 0..<initialBatch {
                enqueueNext()
            }

            while let (item, visitedCount) = try await group.next() {
                try Task.checkCancellation()
                results.append(item)
                completedCount += 1
                totalScannedBytes += item.sizeBytes
                totalEntriesSeen += visitedCount

                onProgress(
                    ScanProgress(
                        currentEntry: item.displayName,
                        scannedItems: totalEntriesSeen,
                        completedTopLevel: completedCount,
                        totalTopLevel: totalTop,
                        scannedBytes: totalScannedBytes
                    )
                )

                enqueueNext()
            }
        }

        return results
    }

    /// Lightweight directory-only listing used by the Move / Copy destination picker.
    func listSubdirectories(at directoryPath: String) throws -> [String] {
        let normalizedDir = PathSafety.normalize(directoryPath)
        let children = try Self.listDirectChildren(of: normalizedDir)
        return children
            .filter { $0.isDirectory && !$0.isSymlink }
            .map(\.path)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    // MARK: - POSIX Enumeration Helpers

    private static func listDirectChildren(of directoryPath: String) throws -> [DirectChild] {
        guard let dir = opendir(directoryPath) else {
            let code = errno
            throw NSError(
                domain: NSPOSIXErrorDomain,
                code: Int(code),
                userInfo: [
                    NSLocalizedDescriptionKey: String(cString: strerror(code)),
                    NSFilePathErrorKey: directoryPath
                ]
            )
        }
        defer { closedir(dir) }

        var children: [DirectChild] = []
        let prefix = directoryPath == "/" ? "/" : directoryPath + "/"

        while let entry = readdir(dir) {
            let name = readEntryName(from: entry)
            if name == "." || name == ".." || name.isEmpty {
                continue
            }
            let fullPath = prefix + name
            var st = stat()
            guard lstat(fullPath, &st) == 0 else {
                continue
            }
            let modeType = st.st_mode & S_IFMT
            let isDirectory = modeType == S_IFDIR
            let isSymlink = modeType == S_IFLNK
            children.append(
                DirectChild(
                    name: name,
                    path: fullPath,
                    statBuf: st,
                    isDirectory: isDirectory,
                    isSymlink: isSymlink
                )
            )
        }

        return children
    }

    private static func measureChild(
        _ child: DirectChild,
        appInfo: AppContainerInfo?,
        totalDeviceBytes: Int64
    ) throws -> (StorageItem, Int) {
        let st = child.statBuf
        let modDate = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec))
        let displayName = appInfo?.displayName
        let subtitle = appInfo?.bundleID

        if !child.isDirectory || child.isSymlink {
            let allocBytes = allocatedSize(of: st)
            let logical = max(0, Int64(st.st_size))
            let item = StorageItem(
                name: child.name,
                displayName: displayName,
                subtitle: subtitle,
                path: child.path,
                isDirectory: false,
                isSymlink: child.isSymlink,
                sizeBytes: allocBytes,
                logicalBytes: logical,
                fileCount: 1,
                folderCount: 0,
                modificationDate: modDate,
                permissions: st.st_mode,
                ownerUID: st.st_uid,
                groupGID: st.st_gid,
                inode: UInt64(st.st_ino),
                totalDeviceBytes: totalDeviceBytes
            )
            return (item, 1)
        }

        if PathSafety.nonTraversableDirectories.contains(child.path) {
            let item = StorageItem(
                name: child.name,
                displayName: displayName,
                subtitle: subtitle,
                path: child.path,
                isDirectory: true,
                isSymlink: false,
                sizeBytes: 0,
                logicalBytes: 0,
                fileCount: 0,
                folderCount: 0,
                modificationDate: modDate,
                permissions: st.st_mode,
                ownerUID: st.st_uid,
                groupGID: st.st_gid,
                inode: UInt64(st.st_ino),
                totalDeviceBytes: totalDeviceBytes
            )
            return (item, 1)
        }

        let summary = try walkDirectoryIteratively(rootPath: child.path, rootStat: st)
        let item = StorageItem(
            name: child.name,
            displayName: displayName,
            subtitle: subtitle,
            path: child.path,
            isDirectory: true,
            isSymlink: false,
            sizeBytes: summary.allocatedBytes,
            logicalBytes: summary.logicalBytes,
            fileCount: summary.fileCount,
            folderCount: summary.folderCount,
            modificationDate: modDate,
            permissions: st.st_mode,
            ownerUID: st.st_uid,
            groupGID: st.st_gid,
            inode: UInt64(st.st_ino),
            totalDeviceBytes: totalDeviceBytes,
            hasAccessError: summary.hadAccessError
        )
        return (item, summary.fileCount + summary.folderCount + 1)
    }

    private static func walkDirectoryIteratively(
        rootPath: String,
        rootStat: stat
    ) throws -> WalkSummary {
        var summary = WalkSummary()
        var visitedDirs = Set<FileIdentity>()
        var visitedHardLinks = Set<FileIdentity>()
        var stack: [String] = [rootPath]
        var iterations = 0

        visitedDirs.insert(FileIdentity(device: rootStat.st_dev, inode: rootStat.st_ino))

        while let currentDir = stack.popLast() {
            iterations += 1
            if (iterations & 31) == 0 {
                try Task.checkCancellation()
            }

            guard let dir = opendir(currentDir) else {
                summary.hadAccessError = true
                continue
            }

            let prefix = currentDir == "/" ? "/" : currentDir + "/"
            var innerCount = 0

            while let entry = readdir(dir) {
                innerCount += 1
                if (innerCount & 63) == 0 && Task.isCancelled {
                    closedir(dir)
                    throw CancellationError()
                }

                let name = readEntryName(from: entry)
                if name == "." || name == ".." || name.isEmpty {
                    continue
                }

                let fullPath = prefix + name
                var st = stat()
                guard lstat(fullPath, &st) == 0 else {
                    summary.hadAccessError = true
                    continue
                }

                let modeType = st.st_mode & S_IFMT
                if modeType == S_IFDIR {
                    if PathSafety.nonTraversableDirectories.contains(fullPath) {
                        summary.folderCount += 1
                        continue
                    }
                    let id = FileIdentity(device: st.st_dev, inode: st.st_ino)
                    if visitedDirs.insert(id).inserted {
                        summary.folderCount += 1
                        stack.append(fullPath)
                    }
                } else {
                    summary.fileCount += 1
                    if st.st_nlink > 1 {
                        let id = FileIdentity(device: st.st_dev, inode: st.st_ino)
                        if !visitedHardLinks.insert(id).inserted {
                            continue
                        }
                    }
                    summary.allocatedBytes += allocatedSize(of: st)
                    summary.logicalBytes += max(0, Int64(st.st_size))
                }
            }

            closedir(dir)
        }

        return summary
    }

    @inline(__always)
    private static func allocatedSize(of st: stat) -> Int64 {
        let blockBytes = Int64(st.st_blocks) * 512
        return blockBytes > 0 ? blockBytes : max(0, Int64(st.st_size))
    }

    @inline(__always)
    private static func readEntryName(from entry: UnsafeMutablePointer<dirent>) -> String {
        let capacity = MemoryLayout.size(ofValue: entry.pointee.d_name)
        return withUnsafePointer(to: &entry.pointee.d_name) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: capacity) { cStr in
                String(cString: cStr)
            }
        }
    }
}
