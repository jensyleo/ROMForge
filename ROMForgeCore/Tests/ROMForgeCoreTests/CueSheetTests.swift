// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation
import Testing
@testable import ROMForgeCore

@Suite("CueSheet")
struct CueSheetTests {
    @Test("FILE lines follow the renamed track, everything else is untouched")
    func rewritesFileLines() throws {
        let cue = "FILE \"Mega Man X4.bin\" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n"
        let out = try #require(CueSheet.rewriting(Data(cue.utf8), renames: ["Mega Man X4.bin": "Mega Man X4 (USA).bin"]))
        #expect(String(decoding: out, as: UTF8.self) == "FILE \"Mega Man X4 (USA).bin\" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n")
    }

    @Test("a sheet that references no renamed file is left alone")
    func unchangedIsNil() {
        let cue = "FILE \"Other.bin\" BINARY\r\n  TRACK 01 MODE2/2352\r\n"
        #expect(CueSheet.rewriting(Data(cue.utf8), renames: ["Mega Man X4.bin": "X.bin"]) == nil)
    }

    @Test("a hash-identified disc archive is offered a rename even though its .cue differs from the DAT's")
    func renamesArchiveIgnoringCue() throws {
        let dat = DATFile(
            header: DATHeader(name: "T", description: "T", version: "1", author: "t"),
            games: [DATGame(name: "Game (USA)", description: "Game (USA)", cloneOf: nil, romOf: nil, roms: [
                DATRom(name: "Game (USA).cue", size: 83, crc: "11111111", md5: nil, sha1: nil),
                DATRom(name: "Game (USA).bin", size: 1000, crc: "22222222", md5: nil, sha1: nil),
            ])]
        )
        let url = URL(fileURLWithPath: "/x/Game.7z")
        func hashed(_ n: String, _ s: Int64, _ crc: String) -> HashedFile {
            HashedFile(file: ScannedFile(url: url, name: n, size: s, modificationDate: Date(timeIntervalSince1970: 1)), hash: FileHash(crc32: crc, md5: nil, sha1: nil))
        }
        let report = try ROMMatcher.match(dat: dat, hashedFiles: [hashed("Game.bin", 1000, "22222222"), hashed("Game.cue", 77, "deadbeef")])
        #expect(report.surplusFiles.contains { $0.misnamedArchiveForGameName == "Game (USA)" })
        #expect(RebuildPlanner.planRepair(matchReport: report).contains(.rename(from: url, to: url.deletingLastPathComponent().appendingPathComponent("Game (USA).7z"))))
    }

    @Test("renaming a track inside a .7z also renames and rewrites its .cue")
    func sevenZipEndToEnd() throws {
        guard (try? SevenZipLocator.locate()) != nil else { return }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("romforge-cue-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let src = dir.appendingPathComponent("src")
        try FileManager.default.createDirectory(at: src, withIntermediateDirectories: true)
        try Data(repeating: 7, count: 4000).write(to: src.appendingPathComponent("Game.bin"))
        try Data("FILE \"Game.bin\" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n".utf8).write(to: src.appendingPathComponent("Game.cue"))
        let archive = dir.appendingPathComponent("Game (USA).7z")
        let binary = try SevenZipLocator.locate()
        _ = try SevenZipRunner.run(executableURL: binary, arguments: ["a", "-bso0", archive.path, src.appendingPathComponent("Game.bin").path, src.appendingPathComponent("Game.cue").path])

        let ops: [RebuildOperation] = [
            .addEntryToZip(targetArchive: archive, entryName: "Game (USA).bin", source: ArchiveEntrySource(source: archive, entryName: "Game (USA).bin", sourceArchiveEntryName: "Game.bin")),
            .removeEntryFromZip(archive: archive, entryName: "Game.bin"),
            .addEntryToZip(targetArchive: archive, entryName: "Game (USA).cue", source: ArchiveEntrySource(source: archive, entryName: "Game (USA).cue", sourceArchiveEntryName: "Game.cue", cueFileRenames: ["Game.bin": "Game (USA).bin"])),
            .removeEntryFromZip(archive: archive, entryName: "Game.cue"),
        ]
        try RebuildExecutor.execute(ops)
        let names = try SevenZipArchiveScanner.scan(archive: archive).map(\.name).sorted()
        #expect(names == ["Game (USA).bin", "Game (USA).cue"])
        let cue = try SevenZipRunner.run(executableURL: binary, arguments: ["e", "-so", archive.path, "Game (USA).cue"])
        #expect(String(decoding: cue, as: UTF8.self) == "FILE \"Game (USA).bin\" BINARY\r\n  TRACK 01 MODE2/2352\r\n    INDEX 01 00:00:00\r\n")
    }

    @Test("a track shared by two releases still identifies the one release whose tracks are all present")
    func sharedTrackPicksCompleteGame() throws {
        func game(_ name: String, track1: String) -> DATGame {
            DATGame(name: name, description: name, cloneOf: nil, romOf: nil, roms: [
                DATRom(name: "\(name).cue", size: 90, crc: "00000000", md5: nil, sha1: nil),
                DATRom(name: "\(name) (Track 1).bin", size: 1000, crc: track1, md5: nil, sha1: nil),
                DATRom(name: "\(name) (Track 2).bin", size: 500, crc: "cccccccc", md5: nil, sha1: nil),
            ])
        }
        let dat = DATFile(header: DATHeader(name: "T", description: "T", version: "1", author: "t"),
                          games: [game("G (Europe)", track1: "eeeeeeee"), game("G (USA)", track1: "aaaaaaaa")])
        let url = URL(fileURLWithPath: "/x/G.7z")
        func hashed(_ n: String, _ s: Int64, _ crc: String) -> HashedFile {
            HashedFile(file: ScannedFile(url: url, name: n, size: s, modificationDate: Date(timeIntervalSince1970: 1)), hash: FileHash(crc32: crc, md5: nil, sha1: nil))
        }
        let report = try ROMMatcher.match(dat: dat, hashedFiles: [hashed("G (Track 1).bin", 1000, "aaaaaaaa"), hashed("G (Track 2).bin", 500, "cccccccc")])
        #expect(report.surplusFiles.allSatisfy { $0.misnamedArchiveForGameName == "G (USA)" })
    }

    @Test("name-only matching: a disc archive named like the game is trusted, and its tracks and sheet are renamed together")
    func nameOnlyMultiFileGame() throws {
        let game = DATGame(name: "G (USA)", description: "G (USA)", cloneOf: nil, romOf: nil, roms: [
            DATRom(name: "G (USA).cue", size: 83, crc: "11111111", md5: nil, sha1: nil),
            DATRom(name: "G (USA) (Track 1).bin", size: 1000, crc: "22222222", md5: nil, sha1: nil),
            DATRom(name: "G (USA) (Track 2).bin", size: 500, crc: "33333333", md5: nil, sha1: nil),
        ])
        let dat = DATFile(header: DATHeader(name: "T", description: "T", version: "1", author: "t"), games: [game])
        let url = URL(fileURLWithPath: "/x/G (USA).7z")
        func skipped(_ n: String, _ s: Int64) -> HashedFile {
            HashedFile(file: ScannedFile(url: url, name: n, size: s, modificationDate: Date(timeIntervalSince1970: 1)), hash: FileHash(crc32: CollectionHasher.skippedMarker, md5: nil, sha1: nil))
        }
        let report = try ROMMatcher.match(dat: dat, hashedFiles: [skipped("G.cue", 77), skipped("G (Track 1).bin", 1000), skipped("G (Track 2).bin", 500)], nameOnlyMatching: true)
        let statuses = report.games[0].matches.map { match -> String in
            switch match.status { case .misnamed: return "misnamed"; case .correct: return "correct"; default: return "other" }
        }
        #expect(statuses == ["misnamed", "misnamed", "misnamed"])
        let ops = RebuildPlanner.planRenameRomsInArchive(matchReport: report)
        let sheet = ops.compactMap { op -> ArchiveEntrySource? in
            if case .addEntryToZip(_, "G (USA).cue", let source) = op { return source } else { return nil }
        }.first
        #expect(sheet?.cueFileRenames == ["G (Track 1).bin": "G (USA) (Track 1).bin", "G (Track 2).bin": "G (USA) (Track 2).bin"])
        #expect(ops.count == 6)
    }

    @Test("files never hashed (name-only) survive in the scan cache, so a scoped rescan keeps them")
    func skippedFilesStayInCache() {
        let file = ScannedFile(url: URL(fileURLWithPath: "/x/Game.iso"), name: "Game.iso", size: 10, modificationDate: Date(timeIntervalSince1970: 5))
        let cache = ScanCache.build(from: [HashedFile(file: file, hash: FileHash(crc32: CollectionHasher.skippedMarker, md5: nil, sha1: nil))])
        #expect(cache.reconstructedHashedFiles().map(\.file.name) == ["Game.iso"])
        #expect(cache.lookup(for: file) == nil)
    }

    @Test("name-only matching: a .wbfs named like the game counts as the DAT's .iso")
    func nameOnlyContainerExtension() throws {
        let game = DATGame(name: "W (USA)", description: "W (USA)", cloneOf: nil, romOf: nil, roms: [DATRom(name: "W (USA).iso", size: 4_000_000_000, crc: "12345678", md5: nil, sha1: nil)])
        let dat = DATFile(header: DATHeader(name: "T", description: "T", version: "1", author: "t"), games: [game])
        let file = ScannedFile(url: URL(fileURLWithPath: "/x/W (USA).wbfs"), name: "W (USA).wbfs", size: 3_000_000_000, modificationDate: Date(timeIntervalSince1970: 1))
        let hashed = HashedFile(file: file, hash: FileHash(crc32: CollectionHasher.skippedMarker, md5: nil, sha1: nil))
        let report = try ROMMatcher.match(dat: dat, hashedFiles: [hashed], nameOnlyMatching: true)
        guard case .correct = report.games[0].matches[0].status else { Issue.record("expected correct, got \(report.games[0].matches[0].status)"); return }
    }
}
