// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation
import Testing
@testable import ROMForgeCore

/// Safety net for systems that already work. Each scenario is one real-world shape of collection
/// (an arcade set, a cartridge console, a disc image, a multi-track disc in an archive, a CHD…),
/// run through the same matcher the app uses, with the outcome pinned per rom.
///
/// Adding or changing a system must never alter these outcomes. If a change makes one fail, either
/// the change is wrong, or the old behaviour was — and then the scenario is updated deliberately,
/// in the same commit, with the reason. Run with `Scripts/check-systems.sh`.
/// Offline and fast: no NAS, no real files, no emulator.
@Suite("SystemRegression")
struct SystemRegressionTests {
    // MARK: - Fixtures

    private static let header = DATHeader(name: "T", description: "T", version: "1", author: "t")

    private static func game(_ name: String, _ roms: [(String, Int64, String)]) -> DATGame {
        DATGame(name: name, description: name, cloneOf: nil, romOf: nil,
                roms: roms.map { DATRom(name: $0.0, size: $0.1, crc: $0.2, md5: nil, sha1: nil) })
    }

    /// A file as the scanner reports it: `container` nil = loose file, otherwise an entry of that archive/CHD.
    private static func file(_ name: String, _ size: Int64, crc: String?, in container: String? = nil) -> HashedFile {
        let url = URL(fileURLWithPath: "/lib/" + (container ?? name))
        let scanned = ScannedFile(url: url, name: name, size: size, modificationDate: Date(timeIntervalSince1970: 1))
        return HashedFile(file: scanned, hash: FileHash(crc32: crc ?? CollectionHasher.skippedMarker, md5: nil, sha1: nil))
    }

    private static func kind(_ status: RomMatchStatus) -> String {
        switch status {
        case .correct: return "correct"
        case .misnamed: return "misnamed"
        case .missing: return "missing"
        case .hashMismatch: return "hashMismatch"
        default: return "other"
        }
    }

    private static func outcome(games: [DATGame], files: [HashedFile], nameOnly: Bool) throws -> (report: MatchReport, kinds: [String: String]) {
        let report = try ROMMatcher.match(dat: DATFile(header: header, games: games), hashedFiles: files, nameOnlyMatching: nameOnly)
        var kinds: [String: String] = [:]
        for result in report.games { for match in result.matches { kinds[match.rom.name] = kind(match.status) } }
        return (report, kinds)
    }

    // MARK: - Arcade (MAME-style): hashes decide, names inside the set must match

    @Test("arcade: a set whose roms match by hash is all correct")
    func arcadeAllCorrect() throws {
        let g = Self.game("pacman", [("a.bin", 100, "aaaaaaaa"), ("b.bin", 200, "bbbbbbbb")])
        let out = try Self.outcome(games: [g], files: [Self.file("a.bin", 100, crc: "aaaaaaaa", in: "pacman.zip"), Self.file("b.bin", 200, crc: "bbbbbbbb", in: "pacman.zip")], nameOnly: false)
        #expect(out.kinds == ["a.bin": "correct", "b.bin": "correct"])
    }

    @Test("arcade: a rom with the right content under another name is misnamed, a missing one stays missing")
    func arcadeMisnamedAndMissing() throws {
        let g = Self.game("pacman", [("a.bin", 100, "aaaaaaaa"), ("b.bin", 200, "bbbbbbbb")])
        let out = try Self.outcome(games: [g], files: [Self.file("x.bin", 100, crc: "aaaaaaaa", in: "pacman.zip")], nameOnly: false)
        #expect(out.kinds == ["a.bin": "misnamed", "b.bin": "missing"])
    }

    @Test("arcade: name-only matching never applies when off — a right-named rom with wrong content is not correct")
    func arcadeWrongContentIsNotTrusted() throws {
        let g = Self.game("pacman", [("a.bin", 100, "aaaaaaaa")])
        let out = try Self.outcome(games: [g], files: [Self.file("a.bin", 100, crc: "deadbeef", in: "pacman.zip")], nameOnly: false)
        #expect(out.kinds["a.bin"] != "correct")
    }

    // MARK: - Cartridge consoles: one rom per game, name-only

    @Test("cartridge, name-only: a loose rom with the game's name is correct without reading it")
    func cartridgeLooseNameOnly() throws {
        let g = Self.game("Game (USA)", [("Game (USA).nes", 1000, "11111111")])
        let out = try Self.outcome(games: [g], files: [Self.file("Game (USA).nes", 1000, crc: nil)], nameOnly: true)
        #expect(out.kinds == ["Game (USA).nes": "correct"])
    }

    @Test("cartridge, name-only: an archive named like the game is trusted even when its one entry is named otherwise")
    func cartridgeArchiveSingleEntry() throws {
        let g = Self.game("Game (USA)", [("Game (USA).nes", 1000, "11111111")])
        let out = try Self.outcome(games: [g], files: [Self.file("whatever.nes", 1000, crc: nil, in: "Game (USA).zip")], nameOnly: true)
        #expect(out.kinds["Game (USA).nes"] == "correct" || out.kinds["Game (USA).nes"] == "misnamed")
    }

    // MARK: - Disc consoles (GameCube / Wii / Saturn / Sega CD / PSX / Dreamcast)

    @Test("disc, name-only: a compressed container (.wbfs/.rvz/.ciso) named like the game counts as the DAT's .iso")
    func discContainerExtension() throws {
        for ext in ["wbfs", "rvz", "ciso", "gcz"] {
            let g = Self.game("Disc (USA)", [("Disc (USA).iso", 4_000_000_000, "22222222")])
            let out = try Self.outcome(games: [g], files: [Self.file("Disc (USA).\(ext)", 3_000_000_000, crc: nil)], nameOnly: true)
            #expect(out.kinds == ["Disc (USA).iso": "correct"], "extension .\(ext)")
        }
    }

    @Test("disc, name-only: a container with a DIFFERENT name is not claimed by the game")
    func discContainerOtherNameNotClaimed() throws {
        let g = Self.game("Disc (USA)", [("Disc (USA).iso", 4_000_000_000, "22222222")])
        let out = try Self.outcome(games: [g], files: [Self.file("Other (USA).wbfs", 3_000_000_000, crc: nil)], nameOnly: true)
        #expect(out.kinds == ["Disc (USA).iso": "missing"])
    }

    @Test("disc, name-only: a CHD's virtual .cue/.bin files match by name without reading any track")
    func chdVirtualFiles() throws {
        let g = Self.game("Sonic (USA)", [("Sonic (USA).cue", 400, "33333333"), ("Sonic (USA) (Track 1).bin", 5000, "44444444")])
        let files = [Self.file("Sonic (USA).cue", 400, crc: nil, in: "Sonic (USA).chd"), Self.file("Sonic (USA) (Track 1).bin", 5000, crc: nil, in: "Sonic (USA).chd")]
        let out = try Self.outcome(games: [g], files: files, nameOnly: true)
        #expect(out.kinds == ["Sonic (USA).cue": "correct", "Sonic (USA) (Track 1).bin": "correct"])
    }

    @Test("disc in an archive, name-only: tracks and sheet named otherwise are paired by extension and track number")
    func multiFileDiscArchiveNameOnly() throws {
        let g = Self.game("G (USA)", [("G (USA).cue", 83, "11111111"), ("G (USA) (Track 1).bin", 1000, "22222222"), ("G (USA) (Track 2).bin", 500, "33333333")])
        let files = [Self.file("G.cue", 77, crc: nil, in: "G (USA).7z"), Self.file("G (Track 1).bin", 1000, crc: nil, in: "G (USA).7z"), Self.file("G (Track 2).bin", 500, crc: nil, in: "G (USA).7z")]
        let out = try Self.outcome(games: [g], files: files, nameOnly: true)
        #expect(out.kinds.values.allSatisfy { $0 == "misnamed" })
        let ops = RebuildPlanner.planRenameRomsInArchive(matchReport: out.report)
        #expect(ops.count == 6, "three entries, each an add + remove")
    }

    @Test("disc in an archive, name-only: two tracks of the same extension are never guessed apart without a track number")
    func ambiguousTracksNotGuessed() throws {
        let g = Self.game("G (USA)", [("G (USA) (Track 1).bin", 1000, "22222222"), ("G (USA) (Track 2).bin", 500, "33333333")])
        let files = [Self.file("one.bin", 1000, crc: nil, in: "G (USA).7z"), Self.file("two.bin", 500, crc: nil, in: "G (USA).7z")]
        let out = try Self.outcome(games: [g], files: files, nameOnly: true)
        #expect(out.kinds.values.allSatisfy { $0 == "missing" })
    }

    @Test("disc, hash mode: an archive with the right tracks under a wrong archive name is offered a rename, .cue ignored")
    func misnamedDiscArchiveByHash() throws {
        let g = Self.game("Game (USA)", [("Game (USA).cue", 83, "11111111"), ("Game (USA).bin", 1000, "22222222")])
        let files = [Self.file("Game.bin", 1000, crc: "22222222", in: "Game.7z"), Self.file("Game.cue", 77, crc: "deadbeef", in: "Game.7z")]
        let out = try Self.outcome(games: [g], files: files, nameOnly: false)
        #expect(out.report.surplusFiles.contains { $0.misnamedArchiveForGameName == "Game (USA)" })
    }

    @Test("disc, hash mode: a track shared by two releases picks the release the archive completes")
    func sharedTrack() throws {
        func release(_ name: String, track1: String) -> DATGame {
            Self.game(name, [("\(name).cue", 90, "00000000"), ("\(name) (Track 1).bin", 1000, track1), ("\(name) (Track 2).bin", 500, "cccccccc")])
        }
        let files = [Self.file("G (Track 1).bin", 1000, crc: "aaaaaaaa", in: "G.7z"), Self.file("G (Track 2).bin", 500, crc: "cccccccc", in: "G.7z")]
        let one = try Self.outcome(games: [release("G (Europe)", track1: "eeeeeeee"), release("G (USA)", track1: "aaaaaaaa")], files: files, nameOnly: false)
        #expect(one.report.surplusFiles.allSatisfy { $0.misnamedArchiveForGameName == "G (USA)" })
    }

    @Test("disc in a folder next to archives, name-only: a loose .cue/.bin folder named like the game is correct")
    func looseDiscFolderInMixedCollection() throws {
        let disc = Self.game("Disc (USA)", [("Disc (USA).cue", 87, "11111111"), ("Disc (USA).bin", 1000, "22222222")])
        let other = Self.game("Other (USA)", [("Other (USA).bin", 500, "33333333")])
        let files = [
            Self.file("Disc (USA).cue", 87, crc: nil, in: "Disc (USA)/Disc (USA).cue"),
            Self.file("Disc (USA).bin", 1000, crc: nil, in: "Disc (USA)/Disc (USA).bin"),
            Self.file("Other (USA).bin", 500, crc: nil, in: "Other (USA).7z"),
        ]
        let out = try Self.outcome(games: [disc, other], files: files, nameOnly: true)
        #expect(out.kinds == ["Disc (USA).cue": "correct", "Disc (USA).bin": "correct", "Other (USA).bin": "correct"])
        #expect(out.report.surplusFiles.isEmpty)
    }

    @Test("disc in a folder: files in a folder named after ANOTHER game are not claimed")
    func looseDiscFolderOtherNameNotClaimed() throws {
        let disc = Self.game("Disc (USA)", [("Disc (USA).cue", 87, "11111111"), ("Disc (USA).bin", 1000, "22222222")])
        let files = [Self.file("Disc (USA).cue", 87, crc: nil, in: "Somewhere/Disc (USA).cue"), Self.file("Disc (USA).bin", 1000, crc: nil, in: "Somewhere/Disc (USA).bin"), Self.file("x.bin", 5, crc: nil, in: "Y.7z")]
        let out = try Self.outcome(games: [disc], files: files, nameOnly: true)
        #expect(out.kinds.values.allSatisfy { $0 == "missing" })
    }

    @Test("wrong archive name, right content: an archive named like no game is that game, misnamed")
    func orphanArchiveWithExactContentIsMisnamed() throws {
        let war = Self.game("God of War (USA)", [("God of War (USA).iso", 5000, "aaaaaaaa")])
        let other = Self.game("Other (USA)", [("Other (USA).iso", 6000, "bbbbbbbb")])
        let files = [
            Self.file("God of War.iso", 5000, crc: "aaaaaaaa", in: "God of War.7z"),
            Self.file("Other (USA).iso", 6000, crc: "bbbbbbbb", in: "Other (USA).7z"),
        ]
        let out = try Self.outcome(games: [war, other], files: files, nameOnly: true)
        #expect(out.kinds["God of War (USA).iso"] == "misnamed")
        #expect(out.kinds["Other (USA).iso"] == "correct")
        #expect(RebuildPlanner.planRenameRomsInArchive(matchReport: out.report).count == 2)
    }

    @Test("wrong archive name: an archive named like ANOTHER game is never taken")
    func archiveNamedLikeAnotherGameNotTaken() throws {
        let war = Self.game("God of War (USA)", [("God of War (USA).iso", 5000, "aaaaaaaa")])
        let other = Self.game("Other (USA)", [("Other (USA).iso", 6000, "bbbbbbbb")])
        let files = [Self.file("God of War.iso", 5000, crc: "aaaaaaaa", in: "Other (USA).7z")]
        for nameOnly in [false, true] {
            let out = try Self.outcome(games: [war, other], files: files, nameOnly: nameOnly)
            #expect(out.kinds["God of War (USA).iso"] != "misnamed")
        }
    }

    @Test("a rom inside a subfolder of its zip is moved to the archive root under the DAT name")
    func romInZipSubfolderIsFlattened() throws {
        let game = Self.game("Ultimate (USA)", [("Ultimate (USA).iso", 5000, "aaaaaaaa")])
        let url = URL(fileURLWithPath: "/lib/Ultimate (USA).zip")
        let scanned = ScannedFile(url: url, name: "a.iso", size: 5000, modificationDate: Date(timeIntervalSince1970: 1), entryPath: "Scene/a.iso")
        let files = [HashedFile(file: scanned, hash: FileHash(crc32: "aaaaaaaa", md5: nil, sha1: nil))]
        let out = try Self.outcome(games: [game], files: files, nameOnly: false)
        #expect(out.kinds["Ultimate (USA).iso"] == "misnamed")
        let ops = RebuildPlanner.planRenameRomsInArchive(matchReport: out.report)
        #expect(ops.count == 2)
        #expect(ops.contains { if case .removeEntryFromZip(_, let name) = $0 { return name == "Scene/a.iso" }; return false })
        #expect(ops.contains { if case .addEntryToZip(_, let name, _) = $0 { return name == "Ultimate (USA).iso" }; return false })
    }

    // MARK: - Scan cache (scoped rescans rebuild everything else from it)

    @Test("scan cache: files that were never hashed survive, so a scoped rescan keeps every other game")
    func cacheKeepsUnhashedFiles() {
        let files = (1...5).map { Self.file("G\($0).iso", 10, crc: nil) }
        let cache = ScanCache.build(from: files)
        #expect(cache.reconstructedHashedFiles().count == 5)
        #expect(cache.lookup(for: files[0].file) == nil, "a placeholder is never served as a real hash")
    }

    @Test("scan cache: hashed files are served from it, unchanged")
    func cacheServesRealHashes() {
        let hashed = Self.file("a.bin", 10, crc: "aaaaaaaa")
        let cache = ScanCache.build(from: [hashed])
        #expect(cache.lookup(for: hashed.file, algorithms: [.crc32])?.hash.crc32 == "aaaaaaaa")
    }
}
