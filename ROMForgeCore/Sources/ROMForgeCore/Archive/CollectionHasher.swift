// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

/// Hashes a scanned collection for matching: loose files are hashed
/// directly, but `.zip` archives are expanded and their entries hashed
/// individually instead of the archive as a whole — most ROM sets ship one
/// ZIP per game, so the DAT's per-ROM entries live inside the archive, not
/// as the archive's own file.
///
/// A ZIP entry's `HashedFile.file.name` is the entry's own name, while
/// `.file.url` points at the *containing* archive (there's no standalone
/// file for a single entry). Callers that plan filesystem operations from a
/// match (e.g. renaming a misnamed ROM) must check
/// `file.url.lastPathComponent == file.name` before doing so — when it
/// doesn't hold, the match came from inside an archive, and the same
/// rename/move logic used for loose files would incorrectly target the
/// archive itself.
public enum CollectionHasher {
    /// One not-yet-hashed zip entry, paired with the loose-file-shaped
    /// `ScannedFile` `CollectionHasher`/`HashedFile` represent it as.
    private struct PendingZipEntry: Sendable {
        let entryFile: ScannedFile
        let archivedFile: ArchivedFile
    }

    /// Same shape as `PendingZipEntry`, for a `.7z` entry — kept as its own
    /// type rather than reused because it's hashed by a different backend
    /// (`SevenZipArchiveHasher`, shelling out to the system's 7-Zip) with a
    /// different signature (no `algorithms`/header-strip support yet).
    private struct PendingSevenZipEntry: Sendable {
        let entryFile: ScannedFile
        let archivedFile: ArchivedFile
    }

    /// A `cache` hit — unchanged size/mtime since a previous scan, for a
    /// loose file, or an unchanged containing archive for a zip entry —
    /// skips re-hashing/re-extracting that file entirely.
    /// - Parameter onProgress: reports one continuous completed/total count
    ///   across both loose-file and zip-entry hashing (whichever order they
    ///   run in) — throttled internally by `ScanProgressCounter`, so this is
    ///   cheap to pass even for a huge collection.
    /// - Parameter onArchiveListed: reports (archivesRead, totalArchives) as
    ///   each zip's central directory is read, before any hashing starts —
    ///   this pass is sequential and, for a collection with many/large
    ///   archives, can itself take long enough to otherwise look like a
    ///   silent hang between "files found on disk" and the first hashing
    ///   progress update.
    /// `rar`, or an old-style numbered volume (`r00`…`r99`).
    public static func isRARVolume(_ lowercasedExtension: String) -> Bool {
        if lowercasedExtension == "rar" { return true }
        return lowercasedExtension.count == 3 && lowercasedExtension.hasPrefix("r")
            && lowercasedExtension.dropFirst().allSatisfy(\.isNumber)
    }

    /// Archive and compression formats ROMForge deliberately does NOT read: it
    /// supports `.zip`, `.7z` and the files consoles themselves use (ROMs, disc
    /// images, `.chd`…). Such a file is skipped — never hashed — and reported.
    public static let unsupportedArchiveExtensions: Set<String> = [
        "arj", "ace", "lzh", "lha", "cab", "tar", "gz", "tgz", "bz2", "tbz", "tbz2", "xz", "txz", "zst", "z", "zipx", "cpio", "sit", "sitx", "zoo", "arc", "rz", "lz", "lzma",
    ]

    public static func isUnsupportedArchive(_ lowercasedExtension: String) -> Bool {
        isRARVolume(lowercasedExtension) || unsupportedArchiveExtensions.contains(lowercasedExtension)
    }

    public static func hash(scannedFiles: [ScannedFile], cache: ScanCache = ScanCache(), algorithms: HashAlgorithms = .all, onProgress: (@Sendable (ScanProgress) -> Void)? = nil, onArchiveListed: (@Sendable (Int, Int) -> Void)? = nil, skipHashing: (@Sendable (ScannedFile) -> Bool)? = nil, expandCHDDiscImages: Bool = false, onCHDImageFailed: (@Sendable (URL, Error) -> Void)? = nil) async throws -> [HashedFile] {
        let zipFiles = scannedFiles.filter { $0.url.pathExtension.lowercased() == "zip" }
        let sevenZipFiles = scannedFiles.filter { $0.url.pathExtension.lowercased() == "7z" }
        // `.chd` files are excluded here, not just from "surplus" reporting
        // downstream — a CHD's own whole-file hash has no relationship to
        // any `DATRom`'s CRC/MD5/SHA1 (it's compressed hunks of raw disk
        // data, not a rom), so hashing it here would only ever waste time
        // computing a hash `ROMMatcher` can never use. `DiskAuditor` audits
        // these separately, by each CHD's own *header* SHA1 (`CHDMatcher`).
        // RAR volumes are excluded too: ROMForge can't read inside a RAR, a
        // whole-file hash can never match a DAT, and a multi-part RAR pack
        // is often several GB per part — real case (2026-10-04): 15+ 2 GB
        // `.rar` parts in one SNES folder made "Scan All Folders" hash tens
        // of GB over the NAS for nothing.
        var looseFiles = scannedFiles.filter {
            let ext = $0.url.pathExtension.lowercased()
            return ext != "zip" && ext != "chd" && ext != "7z" && !isUnsupportedArchive(ext)
        }
        // Files the caller says are never worth reading (an MSU-1 game's `.pcm`
        // audio tracks are hundreds of MB each and no DAT lists them): reported with a
        // placeholder hash that can never match anything, and never opened.
        var unhashedFiles: [HashedFile] = []
        if let skipHashing {
            let skipped = looseFiles.filter(skipHashing)
            if !skipped.isEmpty {
                looseFiles = looseFiles.filter { !skipHashing($0) }
                unhashedFiles = skipped.map { HashedFile(file: $0, hash: FileHash(crc32: skippedMarker, md5: nil, sha1: nil)) }
            }
        }

        // Scanning each archive's own listing (central directory for a
        // zip, `7zz l -slt` for a 7z) is cheap — no decompression yet —
        // and stays sequential; only the actual per-entry
        // decompression+hashing below is worth parallelizing. Doing this
        // pass before hashing anything also lets the total (for `onProgress`)
        // include every archive entry up front, not just loose files.
        var hashedFiles: [HashedFile] = []
        var pendingZip: [PendingZipEntry] = []
        var pendingSevenZip: [PendingSevenZipEntry] = []
        var zipEntryCount = 0
        var sevenZipEntryCount = 0
        let totalArchives = zipFiles.count + sevenZipFiles.count
        var archivesRead = 0
        var emptyZipFiles: [ScannedFile] = []

        for zipFile in zipFiles {
            try Task.checkCancellation()
            if let entries = try hashEntirelyFromCache(zipFile, cache: cache, algorithms: algorithms) {
                hashedFiles.append(contentsOf: entries)
                zipEntryCount += entries.count
                archivesRead += 1
                onArchiveListed?(archivesRead, totalArchives)
                continue
            }
            let entries: [ArchivedFile]
            do {
                entries = try ZipArchiveScanner.scan(archive: zipFile.url)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // A zip whose directory can't be read is a finding about that one file,
                // never a reason to stop scanning the rest.
                hashedFiles.append(corruptPlaceholder(for: zipFile))
                archivesRead += 1
                onArchiveListed?(archivesRead, totalArchives)
                continue
            }
            archivesRead += 1
            onArchiveListed?(archivesRead, totalArchives)
            // A zip with no entries at all still exists on disk — it must
            // show up (as an unknown, removable file), not vanish.
            if entries.isEmpty { emptyZipFiles.append(zipFile) }
            for entry in entries {
                zipEntryCount += 1
                let entryFile = ScannedFile(url: zipFile.url, name: entry.name, size: entry.size, modificationDate: zipFile.modificationDate, entryPath: entry.entryPath)
                if let cached = cache.lookup(for: entryFile, algorithms: algorithms) {
                    hashedFiles.append(cached)
                    continue
                }
                pendingZip.append(PendingZipEntry(entryFile: entryFile, archivedFile: entry))
            }
        }

        // A `.7z` whose own listing can't even be read (almost always:
        // the official 7-Zip isn't installed — `SevenZipError
        // .binaryNotFound`) falls back to being hashed as one opaque loose
        // file instead of vanishing from the scan outright — jensyleo's
        // own report (2026-08-13): a real `.7z` sitting in a ROM folder
        // never appeared anywhere in the result, not even as "surplus",
        // because `.7z` support (`SevenZipArchiveScanner`/`Hasher`, fully
        // built and tested already) was never actually wired into this
        // function — every `.7z` silently fell into `looseFiles` above and
        // got whole-file-hashed as if it were some random unknown file
        // type, which happens to never match a DAT rom's own name, so it
        // read as neither correct NOR surplus depending on downstream
        // archive-name grouping. The whole-archive hash this fallback
        // computes can never match a DAT rom's own CRC/MD5/SHA1 either,
        // but it does still surface the file, correctly, as unrecognized.
        var sevenZipFallbackFiles: [ScannedFile] = []
        for sevenZipFile in sevenZipFiles {
            try Task.checkCancellation()
            if let cachedHashed = try hashEntirelyFromCache(sevenZipFile, cache: cache, algorithms: algorithms) {
                hashedFiles.append(contentsOf: cachedHashed)
                sevenZipEntryCount += cachedHashed.count
                archivesRead += 1
                onArchiveListed?(archivesRead, totalArchives)
                continue
            }
            let entries: [ArchivedFile]
            do {
                entries = try SevenZipArchiveScanner.scan(archive: sevenZipFile.url)
            } catch {
                sevenZipFallbackFiles.append(sevenZipFile)
                archivesRead += 1
                onArchiveListed?(archivesRead, totalArchives)
                continue
            }
            archivesRead += 1
            onArchiveListed?(archivesRead, totalArchives)
            for entry in entries {
                sevenZipEntryCount += 1
                let entryFile = ScannedFile(url: sevenZipFile.url, name: entry.name, size: entry.size, modificationDate: sevenZipFile.modificationDate, entryPath: entry.entryPath)
                if let cached = cache.lookup(for: entryFile, algorithms: algorithms) {
                    hashedFiles.append(cached)
                    continue
                }
                pendingSevenZip.append(PendingSevenZipEntry(entryFile: entryFile, archivedFile: entry))
            }
        }

        // A console system's CD/GD-ROM `.chd` stands for the `.cue` + `.bin` tracks a
        // Redump DAT lists, so each one is expanded into those files (see
        // `CHDDiscImage`). Cached like an archive: unchanged → no reading at all.
        var pendingCHDs: [ScannedFile] = []
        if expandCHDDiscImages {
            for chdFile in scannedFiles where chdFile.url.pathExtension.lowercased() == "chd" {
                try Task.checkCancellation()
                if let cachedEntries = try hashEntirelyFromCache(chdFile, cache: cache, algorithms: algorithms) {
                    hashedFiles.append(contentsOf: cachedEntries)
                } else if let listing = CHDDiscImage.listing(of: chdFile.url) {
                    if skipHashing?(chdFile) == true {
                        // Name-only matching never reads a hash — list the files without decompressing anything.
                        unhashedFiles.append(contentsOf: listing.map {
                            HashedFile(file: ScannedFile(url: chdFile.url, name: $0.name, size: $0.size, modificationDate: chdFile.modificationDate), hash: FileHash(crc32: skippedMarker, md5: nil, sha1: nil))
                        })
                    } else {
                        pendingCHDs.append(chdFile)
                    }
                }
            }
        }

        let allLooseFiles = looseFiles + sevenZipFallbackFiles + emptyZipFiles
        let total = max(allLooseFiles.count + zipEntryCount + sevenZipEntryCount + pendingCHDs.count, 1)
        let progress = onProgress.map { ScanProgressCounter(total: total, onProgress: $0) }
        // Archive entries already served from cache above were never
        // routed through the counter — report them as already-done now, so
        // the total the caller sees still adds up to `total`.
        for _ in 0..<(zipEntryCount - pendingZip.count) { progress?.increment() }
        for _ in 0..<(sevenZipEntryCount - pendingSevenZip.count) { progress?.increment() }

        hashedFiles.append(contentsOf: unhashedFiles)
        hashedFiles.append(contentsOf: try await FileHasher.hash(files: allLooseFiles, cache: cache, algorithms: algorithms, progress: progress))
        hashedFiles.append(contentsOf: try await hashPending(pendingZip, algorithms: algorithms, progress: progress))
        hashedFiles = collapsingCorruptArchives(hashedFiles)
        hashedFiles.append(contentsOf: try await hashPendingCHDs(pendingCHDs, algorithms: algorithms, progress: progress, onFailed: onCHDImageFailed))
        hashedFiles.append(contentsOf: try await hashPendingSevenZip(pendingSevenZip, algorithms: algorithms, progress: progress))
        return hashedFiles
    }

    /// Skips re-listing `archiveFile`'s own directory (a zip's central
    /// directory, or `.7z`'s `7zz l -slt` — a real subprocess per file)
    /// when `cache` already has a complete, still-valid entry set for it
    /// (same mtime as now) — `nil` means the archive must actually be
    /// listed, either because it's new/changed or because some entry
    /// doesn't satisfy `algorithms` yet (e.g. hashing was reconfigured to
    /// want an extra algorithm since the cache was built), in which case a
    /// real re-list is required anyway to get each entry's real
    /// `ArchivedFile` for hashing.
    private static func hashEntirelyFromCache(_ archiveFile: ScannedFile, cache: ScanCache, algorithms: HashAlgorithms) throws -> [HashedFile]? {
        guard let cachedEntries = cache.cachedEntries(forArchive: archiveFile.url, modificationDate: archiveFile.modificationDate) else {
            return nil
        }
        var hashedFiles: [HashedFile] = []
        hashedFiles.reserveCapacity(cachedEntries.count)
        for entry in cachedEntries {
            let entryFile = ScannedFile(url: archiveFile.url, name: entry.name, size: entry.size, modificationDate: archiveFile.modificationDate, entryPath: entry.entryPath)
            guard let cached = cache.lookup(for: entryFile, algorithms: algorithms) else { return nil }
            hashedFiles.append(cached)
        }
        return hashedFiles
    }

    /// Hashes zip entries concurrently, bounded to the number of available
    /// cores — a large collection can have entries spread across many
    /// archives (or many entries in a handful of huge ones), and each
    /// `ZipArchiveHasher.hash` call reopens its own `Archive` handle, so
    /// entries are safe to decompress in parallel just like loose files
    /// already are in `FileHasher`.
    /// Placeholder CRC for an archive that could not be read; it can never match a DAT.
    public static let corruptMarker = "corrupt"
    /// Placeholder CRC of a file deliberately never read (see `skipHashing`) — not a real checksum.
    public static let skippedMarker = "skipped"

    /// The archive itself, reported as one unreadable file named like the zip.
    private static func corruptPlaceholder(for archive: ScannedFile) -> HashedFile {
        HashedFile(file: archive, hash: FileHash(crc32: corruptMarker, md5: nil, sha1: nil))
    }

    private static func hashedZipEntry(_ item: PendingZipEntry, algorithms: HashAlgorithms) -> HashedFile {
        do {
            let (hash, headerStripped) = try ZipArchiveHasher.hash(item.archivedFile, algorithms: algorithms)
            return HashedFile(file: item.entryFile, hash: hash, headerStripped: headerStripped)
        } catch {
            return HashedFile(file: item.entryFile, hash: FileHash(crc32: corruptMarker, md5: nil, sha1: nil))
        }
    }

    /// One corrupt entry makes the whole archive corrupt: its entries are replaced by a single
    /// placeholder for the archive.
    private static func collapsingCorruptArchives(_ files: [HashedFile]) -> [HashedFile] {
        let corruptURLs = Set(files.filter { $0.hash.crc32 == corruptMarker && $0.file.url.lastPathComponent != $0.file.name }.map(\.file.url))
        guard !corruptURLs.isEmpty else { return files }
        var emitted = Set<URL>()
        var result: [HashedFile] = []
        for file in files {
            guard corruptURLs.contains(file.file.url), file.file.url.lastPathComponent != file.file.name else { result.append(file); continue }
            if emitted.insert(file.file.url).inserted {
                let archive = ScannedFile(url: file.file.url, name: file.file.url.lastPathComponent, size: 0, modificationDate: file.file.modificationDate)
                result.append(corruptPlaceholder(for: archive))
            }
        }
        return result
    }

    private static func hashPending(_ pending: [PendingZipEntry], algorithms: HashAlgorithms, progress: ScanProgressCounter?) async throws -> [HashedFile] {
        guard pending.count > 1 else {
            return try pending.map { item in
                try Task.checkCancellation()
                progress?.increment()
                return hashedZipEntry(item, algorithms: algorithms)
            }
        }

        let workerCount = HashingConcurrency.workerCount(for: pending.count, sampleURL: pending.first?.archivedFile.archiveURL)
        let chunks = chunked(pending, into: workerCount)

        let chunkResults = try await withThrowingTaskGroup(of: (Int, [HashedFile]).self) { group in
            for (index, chunk) in chunks.enumerated() {
                group.addTask {
                    var hashed: [HashedFile] = []
                    hashed.reserveCapacity(chunk.count)
                    for item in chunk {
                        try Task.checkCancellation()
                        hashed.append(hashedZipEntry(item, algorithms: algorithms))
                        progress?.increment()
                    }
                    return (index, hashed)
                }
            }
            var ordered = [[HashedFile]](repeating: [], count: chunks.count)
            for try await (index, hashed) in group {
                ordered[index] = hashed
            }
            return ordered
        }
        return chunkResults.flatMap { $0 }
    }

    /// Hashes each pending CD/GD-ROM `.chd` as the `.cue` + `Track N.bin` files it stands for. Two at a
    /// time: each one already spreads its decompression over every core, so more only adds disk
    /// contention. A CHD that can't be rebuilt (a codec or library missing, a track type ROMForge
    /// doesn't handle) is reported through `onFailed` and left out, exactly as `.chd` files were
    /// before this existed.
    private static func hashPendingCHDs(_ pending: [ScannedFile], algorithms: HashAlgorithms, progress: ScanProgressCounter?, onFailed: (@Sendable (URL, Error) -> Void)?) async throws -> [HashedFile] {
        guard !pending.isEmpty else { return [] }
        let chunks = chunked(pending, into: min(2, pending.count))
        let results = try await withThrowingTaskGroup(of: [HashedFile].self) { group in
            for chunk in chunks {
                group.addTask {
                    var hashed: [HashedFile] = []
                    for chd in chunk {
                        try Task.checkCancellation()
                        do {
                            for virtual in try CHDDiscImage.hash(url: chd.url, algorithms: algorithms) {
                                let entry = ScannedFile(url: chd.url, name: virtual.name, size: virtual.size, modificationDate: chd.modificationDate)
                                hashed.append(HashedFile(file: entry, hash: virtual.hash))
                            }
                        } catch is CancellationError {
                            throw CancellationError()
                        } catch {
                            onFailed?(chd.url, error)
                        }
                        progress?.increment()
                    }
                    return hashed
                }
            }
            var all: [HashedFile] = []
            for try await part in group { all.append(contentsOf: part) }
            return all
        }
        return results
    }

    /// Hashes 7z entries concurrently — same reasoning/pattern as
    /// `hashPending` above for zip entries, just against
    /// `SevenZipArchiveHasher` (which shells out to the system's 7-Zip)
    /// instead of `ZIPFoundation`. No `algorithms`/header-strip support yet
    /// (`SevenZipArchiveHasher.hash` always computes every checksum and
    /// never attempts a header-stripped match) — a real, documented gap,
    /// not an oversight, left for a future pass.
    /// One unreadable or oversized 7z entry must not abort the whole scan (zip entries already
    /// degrade to the corrupt placeholder the same way); only cancellation propagates.
    private static func hashSevenZipItem(_ item: PendingSevenZipEntry, algorithms: HashAlgorithms) throws -> FileHash {
        do {
            return try SevenZipArchiveHasher.hash(item.archivedFile, algorithms: algorithms)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            return FileHash(crc32: corruptMarker, md5: nil, sha1: nil)
        }
    }

    private static func hashPendingSevenZip(_ pending: [PendingSevenZipEntry], algorithms: HashAlgorithms, progress: ScanProgressCounter?) async throws -> [HashedFile] {
        guard pending.count > 1 else {
            return try pending.map { item in
                try Task.checkCancellation()
                let hash = try hashSevenZipItem(item, algorithms: algorithms)
                progress?.increment()
                return HashedFile(file: item.entryFile, hash: hash, headerStripped: nil)
            }
        }

        let workerCount = HashingConcurrency.workerCount(for: pending.count, sampleURL: pending.first?.archivedFile.archiveURL)
        let chunks = chunked(pending, into: workerCount)

        let chunkResults = try await withThrowingTaskGroup(of: (Int, [HashedFile]).self) { group in
            for (index, chunk) in chunks.enumerated() {
                group.addTask {
                    var hashed: [HashedFile] = []
                    hashed.reserveCapacity(chunk.count)
                    for item in chunk {
                        try Task.checkCancellation()
                        let hash = try hashSevenZipItem(item, algorithms: algorithms)
                        hashed.append(HashedFile(file: item.entryFile, hash: hash, headerStripped: nil))
                        progress?.increment()
                    }
                    return (index, hashed)
                }
            }
            var ordered = [[HashedFile]](repeating: [], count: chunks.count)
            for try await (index, hashed) in group {
                ordered[index] = hashed
            }
            return ordered
        }
        return chunkResults.flatMap { $0 }
    }

    private static func chunked<T>(_ items: [T], into count: Int) -> [[T]] {
        guard count > 1 else { return [items] }
        let size = (items.count + count - 1) / count
        return stride(from: 0, to: items.count, by: size).map {
            Array(items[$0..<min($0 + size, items.count)])
        }
    }
}
