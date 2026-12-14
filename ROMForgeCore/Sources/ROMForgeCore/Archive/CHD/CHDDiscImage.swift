// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

/// One track of a CD / GD-ROM CHD, as recorded in its `CHT2`/`CHTR`/`CHGD`/`CHGT`
/// metadata (MAME's `cdrom.cpp` text format: `TRACK:1 TYPE:MODE1_RAW … FRAMES:600 PAD:150 …`).
public struct CHDTrack: Equatable, Sendable {
    public let number: Int
    public let type: String
    public let frames: Int
    /// GD-ROM only: frames at the end of `frames` that are padding, not track data.
    public let pad: Int
    public let pregap: Int
    /// `true` when the pregap frames are stored in the CHD ahead of the track data.
    public let pregapInFile: Bool

    public var isAudio: Bool { type == "AUDIO" }
    /// Frames that hold real track data.
    public var dataFrames: Int { max(frames - pad, 0) }
}

/// The kind of disc a CHD holds, which decides how Redump lays its tracks out.
public enum CHDDiscKind: Equatable, Sendable {
    case cd
    case gdrom
}

/// One file of the Redump-style image a CD/GD-ROM CHD stands for — a `.cue` or a
/// `Track N.bin` — with its size and hashes, computed without writing anything to disk.
public struct CHDVirtualFile: Equatable, Sendable {
    public let name: String
    public let size: Int64
    public let hash: FileHash
}

public enum CHDDiscImageError: Error, Equatable {
    case notADiscImage
    case unsupportedTrackType(String)
    case unsupportedFrameLayout
}

/// Rebuilds the files a CD/GD-ROM CHD was made from (the Redump layout: one `.cue`
/// plus one `.bin` per track) and hashes them, so a DAT that lists the original
/// tracks can recognise the CHD. A CHD's own header hash covers the whole disc, so it
/// can never match those per-track entries.
public enum CHDDiscImage {
    private static let frameSize = 2448
    private static let sectorSize = 2352
    /// A GD-ROM audio track that follows a track with this much padding starts with
    /// this many frames of silence (Redump keeps them in the track's `.bin`).
    private static let gdPregapFrames = 150

    // MARK: Track table

    public static func readTracks(of url: URL) throws -> (kind: CHDDiscKind, tracks: [CHDTrack], header: CHDHeader) {
        let header = try CHDHeaderReader.read(contentsOf: url)
        guard header.metaOffset != 0, let handle = FileHandle(forReadingAtPath: url.path) else {
            throw CHDDiscImageError.notADiscImage
        }
        defer { try? handle.close() }

        var kind: CHDDiscKind?
        var tracks: [CHDTrack] = []
        var offset = header.metaOffset
        var visited = 0
        while offset != 0, visited < 1024 {
            visited += 1
            try handle.seek(toOffset: offset)
            guard let head = try handle.read(upToCount: 16), head.count == 16 else { break }
            let tag = String(decoding: head.prefix(4), as: UTF8.self)
            let length = head[head.startIndex + 5 ..< head.startIndex + 8].reduce(0) { ($0 << 8) | Int($1) }
            let next = head[head.startIndex + 8 ..< head.startIndex + 16].reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
            if ["CHT2", "CHTR", "CHGD", "CHGT"].contains(tag), length > 0, length < 4096,
               let body = try handle.read(upToCount: length) {
                let text = String(decoding: body.prefix { $0 != 0 }, as: UTF8.self)
                if let track = parseTrack(text) {
                    tracks.append(track)
                    kind = (tag == "CHGD" || tag == "CHGT") ? .gdrom : .cd
                }
            }
            offset = next
        }
        guard let kind, !tracks.isEmpty else { throw CHDDiscImageError.notADiscImage }
        return (kind, tracks.sorted { $0.number < $1.number }, header)
    }

    private static func parseTrack(_ text: String) -> CHDTrack? {
        var fields: [String: String] = [:]
        for token in text.split(separator: " ") {
            let parts = token.split(separator: ":", maxSplits: 1)
            if parts.count == 2 { fields[String(parts[0])] = String(parts[1]) }
        }
        guard let number = fields["TRACK"].flatMap(Int.init), let type = fields["TYPE"], let frames = fields["FRAMES"].flatMap(Int.init) else {
            return nil
        }
        return CHDTrack(
            number: number,
            type: type,
            frames: frames,
            pad: fields["PAD"].flatMap(Int.init) ?? 0,
            pregap: fields["PREGAP"].flatMap(Int.init) ?? 0,
            pregapInFile: fields["PGTYPE"]?.hasPrefix("V") ?? false
        )
    }

    // MARK: Plan

    enum Source {
        case zeros(frames: Int)
        case frames(start: Int, count: Int, swapBytes: Bool)
    }

    struct PlannedBin {
        let name: String
        let source: [Source]
        var byteCount: Int64 {
            source.reduce(0) { $0 + Int64(frames(of: $1)) * Int64(CHDDiscImage.sectorSize) }
        }
        private func frames(of source: Source) -> Int {
            switch source {
            case .zeros(let n): return n
            case .frames(_, let n, _): return n
            }
        }
    }

    /// Whether this track's frames can be turned into Redump's 2352-byte sectors.
    private static func isRawSectorTrack(_ track: CHDTrack) -> Bool {
        track.type == "AUDIO" || track.type == "MODE1_RAW" || track.type == "MODE2_RAW"
    }

    private static func timecode(_ frames: Int) -> String {
        String(format: "%02d:%02d:%02d", frames / 4500, (frames / 75) % 60, frames % 75)
    }

    private static func cueMode(_ track: CHDTrack) -> String {
        switch track.type {
        case "AUDIO": return "AUDIO"
        case "MODE2_RAW": return "MODE2/2352"
        default: return "MODE1/2352"
        }
    }

    /// Builds the plan: one entry per `Track N.bin`, plus the text of the `.cue`.
    static func plan(kind: CHDDiscKind, tracks: [CHDTrack], baseName: String) -> (bins: [PlannedBin], cue: String) {
        let digits = tracks.count >= 10 ? 2 : 1
        func binName(_ number: Int) -> String {
            "\(baseName) (Track \(String(format: "%0\(digits)d", number))).bin"
        }

        var bins: [PlannedBin] = []
        var cue = ""
        var physicalStart = 0
        var previousPad = 0
        for (position, track) in tracks.enumerated() {
            let start = physicalStart
            physicalStart += (track.frames + 3) / 4 * 4

            var segments: [Source] = []
            var indexOne = 0
            switch kind {
            case .gdrom:
                if track.isAudio, position > 0, previousPad >= gdPregapFrames {
                    segments.append(.zeros(frames: gdPregapFrames))
                    indexOne = gdPregapFrames
                }
                segments.append(.frames(start: start, count: track.dataFrames, swapBytes: track.isAudio))
            case .cd:
                segments.append(.frames(start: start, count: track.frames, swapBytes: track.isAudio))
                if track.pregapInFile { indexOne = track.pregap }
            }
            previousPad = track.pad
            bins.append(PlannedBin(name: binName(track.number), source: segments))

            if kind == .gdrom {
                if position == 0 { cue += "REM SINGLE-DENSITY AREA\r\n" }
                if position == 2 { cue += "REM HIGH-DENSITY AREA\r\n" }
            }
            cue += "FILE \"\(binName(track.number))\" BINARY\r\n"
            cue += "  TRACK \(String(format: "%02d", track.number)) \(cueMode(track))\r\n"
            if indexOne > 0 { cue += "    INDEX 00 00:00:00\r\n" }
            cue += "    INDEX 01 \(timecode(indexOne))\r\n"
        }
        return (bins, cue)
    }

    /// The names and sizes of the files `hash` would produce, from the track table
    /// alone — cheap, no hunk is read. `nil` when the CHD isn't a disc image ROMForge can rebuild.
    public static func listing(of url: URL) -> [(name: String, size: Int64)]? {
        guard let (kind, tracks, header) = try? readTracks(of: url),
              tracks.allSatisfy(isRawSectorTrack),
              Int(header.hunkBytes) % frameSize == 0, Int(header.unitBytes) == frameSize else { return nil }
        let baseName = url.deletingPathExtension().lastPathComponent
        let planned = plan(kind: kind, tracks: tracks, baseName: baseName)
        return [(baseName + ".cue", Int64(planned.cue.utf8.count))] + planned.bins.map { ($0.name, $0.byteCount) }
    }

    // MARK: Hashing

    /// Decompresses `url` once and returns the hash of the `.cue` and every track's `.bin`.
    public static func hash(url: URL, algorithms: HashAlgorithms = .all) throws -> [CHDVirtualFile] {
        let (kind, tracks, header) = try readTracks(of: url)
        guard Int(header.hunkBytes) % frameSize == 0, Int(header.unitBytes) == frameSize else {
            throw CHDDiscImageError.unsupportedFrameLayout
        }
        if let unsupported = tracks.first(where: { !isRawSectorTrack($0) }) {
            throw CHDDiscImageError.unsupportedTrackType(unsupported.type)
        }
        let baseName = url.deletingPathExtension().lastPathComponent
        let planned = plan(kind: kind, tracks: tracks, baseName: baseName)
        let reader = try CHDHunkReader(contentsOf: url)
        let framesPerHunk = Int(header.hunkBytes) / frameSize

        var result: [CHDVirtualFile] = []
        let cueData = Data(planned.cue.utf8)
        var cueHasher = StreamingHasher(algorithms: algorithms)
        cueHasher.update(cueData)
        result.append(CHDVirtualFile(name: baseName + ".cue", size: Int64(cueData.count), hash: cueHasher.finalize()))

        let zeroFrame = Data(count: sectorSize)
        for bin in planned.bins {
            var hasher = StreamingHasher(algorithms: algorithms)
            for source in bin.source {
                switch source {
                case .zeros(let count):
                    for _ in 0..<count { hasher.update(zeroFrame) }
                case .frames(let start, let count, let swapBytes):
                    var frame = start
                    let end = start + count
                    let batchHunks = 64
                    while frame < end {
                        try Task.checkCancellation()
                        let firstHunk = frame / framesPerHunk
                        let lastHunk = (end - 1) / framesPerHunk
                        let hunks = try reader.readHunks(firstHunk ..< min(firstHunk + batchHunks, lastHunk + 1))
                        var chunk = Data(capacity: hunks.count * Int(header.hunkBytes))
                        for (offset, hunk) in hunks.enumerated() {
                            let hunkIndex = firstHunk + offset
                            let first = frame - hunkIndex * framesPerHunk
                            let n = min(framesPerHunk - first, end - frame)
                            for k in 0..<n {
                                let from = (first + k) * frameSize
                                guard from + sectorSize <= hunk.count else { throw CHDDiscImageError.unsupportedFrameLayout }
                                chunk.append(contentsOf: hunk[from ..< from + sectorSize])
                            }
                            frame += n
                        }
                        if swapBytes {
                            chunk.withUnsafeMutableBytes { raw in
                                let bytes = raw.bindMemory(to: UInt8.self)
                                var i = 0
                                while i + 1 < bytes.count { bytes.swapAt(i, i + 1); i += 2 }
                            }
                        }
                        hasher.update(chunk)
                    }
                }
            }
            result.append(CHDVirtualFile(name: bin.name, size: bin.byteCount, hash: hasher.finalize()))
        }
        return result
    }
}
