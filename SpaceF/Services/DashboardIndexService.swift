import Darwin
import Foundation

/// Background POSIX indexer powering the Bento Storage Dashboard and Cleaner tabs:
/// - Category totals & top largest files per bucket
/// - Large Files Finder (>= 50 MB, filtered live in UI by threshold)
/// - Empty folders & 0-byte files
/// - Safe-to-clear app `Library/Caches` and `tmp` directories
actor DashboardIndexService {
    private struct FileIdentity: Hashable, Sendable {
        let device: dev_t
        let inode: ino_t
    }

    private struct CacheCandidate: Sendable {
        let path: String
        let name: String
        let statBuf: stat
        var bytes: Int64 = 0
        var fileCount: Int = 0
        var folderCount: Int = 0
    }

    private let maxFilesPerCategory = 250
    private let maxEmptyItems = 250
    private let largeFloorBytes: Int64 = 52_428_800 // 50 MB minimum floor

    func buildIndex(
        rootPath: String,
        totalDeviceBytes: Int64,
        onProgress: @escaping @Sendable (Int, Int64, String) -> Void
    ) async throws -> StorageIndexSnapshot {
        let normalizedRoot = PathSafety.normalize(rootPath)
        var stack: [String] = [normalizedRoot]
        var visitedDirs = Set<FileIdentity>()
        var visitedHardLinks = Set<FileIdentity>()

        var categoryTotals: [DashboardCategory: Int64] = [:]
        var categoryCounts: [DashboardCategory: Int] = [:]
        var categoryFiles: [DashboardCategory: [StorageItem]] = [:]

        var largeFiles: [StorageItem] = []
        var emptyDirs: [StorageItem] = []
        var zeroByteFiles: [StorageItem] = []
        var cacheRoots: [String: CacheCandidate] = [:]

        var totalIndexedBytes: Int64 = 0
        var totalFilesScanned = 0
        var lastEmitCount = 0

        if let rootStat = Self.lstatInfo(normalizedRoot) {
            visitedDirs.insert(FileIdentity(device: rootStat.st_dev, inode: rootStat.st_ino))
        }

        while let currentDir = stack.popLast() {
            if (totalFilesScanned - lastEmitCount) >= 400 {
                try Task.checkCancellation()
                lastEmitCount = totalFilesScanned
                onProgress(totalFilesScanned, totalIndexedBytes, (currentDir as NSString).lastPathComponent)
            }

            if PathSafety.nonTraversableDirectories.contains(currentDir) {
                continue
            }

            guard let dir = opendir(currentDir) else { continue }
            let prefix = currentDir == "/" ? "/" : currentDir + "/"
            var childCount = 0
            var activeCacheKey: String?

            // Identify if `currentDir` is inside an already-detected cache/tmp root.
            for key in cacheRoots.keys where currentDir == key || currentDir.hasPrefix(key + "/") {
                activeCacheKey = key
                break
            }

            while let entry = readdir(dir) {
                let name = Self.readEntryName(from: entry)
                if name == "." || name == ".." || name.isEmpty {
                    continue
                }

                let fullPath = prefix + name
                guard let st = Self.lstatInfo(fullPath) else { continue }
                childCount += 1

                let modeType = st.st_mode & S_IFMT
                let modDate = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec))

                if modeType == S_IFDIR {
                    let id = FileIdentity(device: st.st_dev, inode: st.st_ino)
                    guard visitedDirs.insert(id).inserted else { continue }

                    if let cacheKey = activeCacheKey {
                        cacheRoots[cacheKey]?.folderCount += 1
                    } else if Self.isSafeCacheOrTempFolder(path: fullPath, name: name) {
                        cacheRoots[fullPath] = CacheCandidate(
                            path: fullPath,
                            name: Self.cacheDisplayLabel(for: fullPath),
                            statBuf: st
                        )
                    }

                    stack.append(fullPath)
                } else if modeType == S_IFREG {
                    totalFilesScanned += 1
                    var alloc = Self.allocatedSize(of: st)
                    let logical = max(0, Int64(st.st_size))

                    if st.st_nlink > 1 {
                        let id = FileIdentity(device: st.st_dev, inode: st.st_ino)
                        if !visitedHardLinks.insert(id).inserted {
                            alloc = 0
                        }
                    }

                    totalIndexedBytes += alloc

                    if let cacheKey = activeCacheKey {
                        cacheRoots[cacheKey]?.bytes += alloc
                        cacheRoots[cacheKey]?.fileCount += 1
                    }

                    let category = DashboardCategory.classify(path: fullPath, name: name)
                    categoryTotals[category, default: 0] += alloc
                    categoryCounts[category, default: 0] += 1

                    let needsItem = alloc >= largeFloorBytes
                        || logical == 0
                        || (categoryFiles[category]?.count ?? 0) < maxFilesPerCategory
                        || alloc > (categoryFiles[category]?.last?.sizeBytes ?? 0)

                    if needsItem {
                        let item = StorageItem(
                            name: name,
                            path: fullPath,
                            isDirectory: false,
                            isSymlink: false,
                            sizeBytes: alloc,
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

                        if alloc >= largeFloorBytes {
                            largeFiles.append(item)
                        }
                        if logical == 0 && zeroByteFiles.count < maxEmptyItems {
                            zeroByteFiles.append(item)
                        }

                        var bucket = categoryFiles[category] ?? []
                        bucket.append(item)
                        if bucket.count > maxFilesPerCategory + 40 {
                            bucket.sort { $0.sizeBytes > $1.sizeBytes }
                            bucket.removeLast(bucket.count - maxFilesPerCategory)
                        }
                        categoryFiles[category] = bucket
                    }
                }
            }

            closedir(dir)

            // Detect empty non-protected directories.
            if childCount == 0,
               currentDir != normalizedRoot,
               emptyDirs.count < maxEmptyItems,
               PathSafety.deletionBlockReason(for: currentDir) == nil,
               let st = Self.lstatInfo(currentDir) {
                let emptyItem = StorageItem(
                    name: (currentDir as NSString).lastPathComponent,
                    path: currentDir,
                    isDirectory: true,
                    isSymlink: false,
                    sizeBytes: 0,
                    logicalBytes: 0,
                    fileCount: 0,
                    folderCount: 0,
                    modificationDate: Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec)),
                    permissions: st.st_mode,
                    ownerUID: st.st_uid,
                    groupGID: st.st_gid,
                    inode: UInt64(st.st_ino),
                    totalDeviceBytes: totalDeviceBytes
                )
                emptyDirs.append(emptyItem)
            }
        }

        // Finalize sorted category summaries.
        var summaries: [DashboardCategory: CategorySummary] = [:]
        for category in DashboardCategory.allCases {
            var top = categoryFiles[category] ?? []
            top.sort { $0.sizeBytes > $1.sizeBytes }
            if top.count > maxFilesPerCategory {
                top = Array(top.prefix(maxFilesPerCategory))
            }
            summaries[category] = CategorySummary(
                category: category,
                totalBytes: categoryTotals[category] ?? 0,
                fileCount: categoryCounts[category] ?? 0,
                topFiles: top
            )
        }

        largeFiles.sort { $0.sizeBytes > $1.sizeBytes }

        let cacheItems = cacheRoots.values
            .filter { $0.bytes > 0 }
            .map { candidate in
                StorageItem(
                    name: candidate.name,
                    path: candidate.path,
                    isDirectory: true,
                    isSymlink: false,
                    sizeBytes: candidate.bytes,
                    logicalBytes: candidate.bytes,
                    fileCount: candidate.fileCount,
                    folderCount: candidate.folderCount,
                    modificationDate: Date(timeIntervalSince1970: TimeInterval(candidate.statBuf.st_mtimespec.tv_sec)),
                    permissions: candidate.statBuf.st_mode,
                    ownerUID: candidate.statBuf.st_uid,
                    groupGID: candidate.statBuf.st_gid,
                    inode: UInt64(candidate.statBuf.st_ino),
                    totalDeviceBytes: totalDeviceBytes
                )
            }
            .sorted { $0.sizeBytes > $1.sizeBytes }

        onProgress(totalFilesScanned, totalIndexedBytes, "Done")

        return StorageIndexSnapshot(
            scannedRoot: normalizedRoot,
            scannedAt: Date(),
            totalIndexedBytes: totalIndexedBytes,
            totalFilesScanned: totalFilesScanned,
            categories: summaries,
            largeFiles: largeFiles,
            cacheDirectories: cacheItems,
            emptyDirectories: emptyDirs,
            zeroByteFiles: zeroByteFiles
        )
    }

    // MARK: - Helpers

    private static func isSafeCacheOrTempFolder(path: String, name: String) -> Bool {
        let lowerName = name.lowercased()
        let lowerPath = path.lowercased()
        // Never treat root `/Library/Caches` as safe-to-clear.
        if PathSafety.deletionBlockReason(for: path) != nil {
            return false
        }
        if lowerName == "tmp" && (lowerPath.contains("/containers/data/application/") || lowerPath.hasSuffix("/tmp")) {
            return true
        }
        if lowerName == "caches" && lowerPath.hasSuffix("/library/caches") && lowerPath != "/library/caches" {
            return true
        }
        return false
    }

    private static func cacheDisplayLabel(for path: String) -> String {
        let parts = path.split(separator: "/").map(String.init)
        if parts.count >= 2 {
            let tail = parts.suffix(2).joined(separator: "/")
            return tail
        }
        return (path as NSString).lastPathComponent
    }

    @inline(__always)
    private static func lstatInfo(_ path: String) -> stat? {
        var st = stat()
        return lstat(path, &st) == 0 ? st : nil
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
