// ROMForge — a native ROM collection manager for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Dispatch
import Foundation

/// Compares expected ROMs (from a `DATFile`) against hashed local files,
/// matching on size and whichever hashes the DAT declares (CRC/MD5/SHA1) —
/// never on filename alone, per the "no unverified reporting" design rule.
///
/// Candidates are looked up through a hash index rather than a linear scan,
/// so matching a large DAT (tens of thousands of ROMs) against a large
/// collection stays roughly linear instead of quadratic.
public enum ROMMatcher {
    /// `onProgress`, when given, is called periodically (throttled — not
    /// once per game, which would be tens of thousands of calls on a full
    /// MAME DAT) with `(gamesProcessed, totalGames)` during phase 1 below —
    /// the expensive part this same doc comment already describes as
    /// having measured over ten minutes on a large real scan. Without it, a
    /// UI has no way to show real progress for however long that phase
    /// takes; the previous state (a bare, indeterminate spinner for the
    /// whole "Comparing against the database…" step) read as a possible
    /// stall no matter how long it actually took.
    ///
    /// `throws` only ever propagates `CancellationError` — real bug found
    /// live by jensyleo (2026-08-04): pressing Cancel mid-scan showed the
    /// "scan cancelled" warning immediately (`LibraryViewModel.cancelCurrentOperation()`
    /// sets that eagerly), but the scan itself kept running all the way to
    /// completion regardless, only reporting "cancelled" once the *entire*
    /// scan had already finished on its own. First attempt (`Task.checkCancellation()`
    /// at entry and between phase 1/phase 2) missed the actual bottleneck
    /// entirely: phase 1 (`computePerGameCandidates`, below) is the
    /// multi-minute part on a large scan, and it runs on
    /// `DispatchQueue.concurrentPerform`'s raw GCD worker threads — which
    /// are never "inside" any `Task` at all, so `Task.isCancelled` there
    /// unconditionally reads `false` no matter what, and checking it would
    /// have been silently pointless. `cancellationFlag` is the fix: a
    /// plain, lock-protected flag `LibraryViewModel` sets directly
    /// (independent of `Task` cancellation entirely) and phase 1's workers
    /// poll periodically — the only mechanism that can actually interrupt
    /// GCD-dispatched work like this.
    /// - Parameter recentlyScannedPaths: jensyleo's own explicit rule
    ///   (2026-09-16), after finding the SAME game's content physically
    ///   duplicated across two ROM folders (e.g. `naomi.zip` in both
    ///   "SEGA" and "CPS2") always flagged the SAME one as redundant no
    ///   matter which folder was actually just scanned — the claim below
    ///   was previously decided purely by `hashedFiles`' own array order
    ///   (itself just an alphabetical `(path, name)` sort, see
    ///   `LibraryViewModel.scan`'s own doc comment on why), with zero
    ///   awareness of what the user just did: "si hay archivos/roms
    ///   redundantes, estas deben quedar declaradas como redundantes en
    ///   la ÚLTIMA carpeta escaneada." A file whose path falls under one
    ///   of these folders is deprioritized as a claim candidate — tried
    ///   only after every candidate NOT just rescanned — so the
    ///   just-rescanned copy is the one left unclaimed (reported
    ///   "Duplicated archive, not needed here") whenever an
    ///   already-claimed twin exists elsewhere. Empty by default,
    ///   preserving the original array-order behavior for any caller that
    ///   doesn't pass this (every existing test, and any scan with no
    ///   real notion of "what did the user just scan").
    /// `nameOnlyMatching` — jensyleo's own request (2026-09-28), for
    /// non-MAME (console/computer) collections: "no valide ni el CRC ni el
    /// hash, que solo revise los nombres." When `true`, a rom counts as
    /// `.correct` the moment SOME file already sits in its own game's
    /// archive under its exact expected name (`nameMatchIndex`, already
    /// computed by `computePerGameCandidates` below for the EXISTING
    /// `.hashMismatch` check — this mode just trusts that name-slot outright
    /// instead of then verifying its content) — otherwise `.missing`. This
    /// branch runs BEFORE any of the hash-indexed candidate resolution
    /// further down and never touches it, so the default (`false`, every
    /// existing scan — MAME and console alike) is provably byte-for-byte
    /// unchanged.
    /// `nameOnlyRequireSize` — only read together with `nameOnlyMatching`:
    /// the right-named file must also have the size the DAT declares (a
    /// leading copier header of 16 or 512 bytes is tolerated), otherwise it
    /// is reported "Bad" (`.hashMismatch`). Needs no file read — catches
    /// truncated or half-downloaded images without hashing anything.
    public static func match(
        dat: DATFile, hashedFiles: [HashedFile], onProgress: (@Sendable (Int, Int) -> Void)? = nil, cancellationFlag: CancellationFlag? = nil,
        recentlyScannedPaths: [URL] = [], nameOnlyMatching: Bool = false, nameOnlyRequireSize: Bool = false, nameSimilarityThreshold: Double? = nil
    ) throws -> MatchReport {
        try Task.checkCancellation()
        let recentlyScannedPrefixes = recentlyScannedPaths.map(\.path)
        let isRecentlyScanned: [Bool] = recentlyScannedPrefixes.isEmpty
            ? Array(repeating: false, count: hashedFiles.count)
            : hashedFiles.map { file in recentlyScannedPrefixes.contains { ScanCache.key(file.file.url.path, isUnder: $0) } }
        let crcIndex = indexOptional(hashedFiles, by: \.hash.crc32)
        let md5Index = indexOptional(hashedFiles, by: \.hash.md5)
        let sha1Index = indexOptional(hashedFiles, by: \.hash.sha1)
        let sizeIndex = index(hashedFiles, by: \.file.size)
        // Mirror indices over each file's header-stripped identity, when it
        // has one, so a headered console dump (e.g. an iNES ROM with its
        // 16-byte header) can still be found by a headerless DAT entry's
        // declared hash/size.
        let crcIndexStripped = indexStrippedOptional(hashedFiles, by: \.hash.crc32)
        let md5IndexStripped = indexStrippedOptional(hashedFiles, by: \.hash.md5)
        let sha1IndexStripped = indexStrippedOptional(hashedFiles, by: \.hash.sha1)
        let sizeIndexStripped = indexStripped(hashedFiles, by: \.size)

        // A split-set game's own-rom list only ever has entries the DAT
        // considers uniquely its own (parent/BIOS roms are already excluded
        // upstream by `MAMESetLayoutPlanner`) — but a large MAME DAT still
        // has many *unrelated* machines independently declaring the same
        // shared hardware ROM as their own, non-`merge=`, rom (e.g. several
        // arcade PCB reference sets and the `neogeo` BIOS itself all declare
        // `sfix.sfix`/`sm1.sm1`). Matching against one flat pool with
        // first-match-wins meant a machine the user doesn't even own (and
        // has no archive for) could still "steal" a real file belonging to
        // one they do, just by coming first in DAT order — reporting the
        // real one "missing". When the scan is zip-organized, each game is
        // restricted to candidates from its own same-named archive, with no
        // cross-archive fallback: a split-mode game's own roms are only
        // ever expected to live in its own archive, so if that archive
        // isn't present, every one of its roms is correctly "missing"
        // rather than resolved from an unrelated archive. A loose-file
        // scan (no archive concept at all) keeps the original unrestricted
        // pooling, since there's nothing to scope by.
        var archiveNameIndex = indexByArchiveName(hashedFiles)
        // File indices whose archive name matched its game only approximately (see below).
        var approximateNameIndices = Set<Int>()
        let isArchiveOrganized = hashedFiles.contains { $0.file.url.lastPathComponent != $0.file.name }
        // Every hashed file's own entry name, regardless of hash — the only
        // way to detect a genuine "Bad" (`RomMatchStatus.hashMismatch`):
        // something sitting in this rom's own expected slot (same name, own
        // archive) whose *content* is wrong, which by definition a
        // hash-keyed index alone could never find.
        var nameIndex = index(hashedFiles, by: \.file.name)
        // An archive whose own name matches some *other* real DAT game is
        // "claimed" by that game — still consulted below by
        // `.foundElsewhere`'s own gate (`isInClaimedArchive`), purely to
        // decide whether a rom missing from its own archive but visible
        // elsewhere is worth mentioning informationally. No archive, claimed
        // or not, is ever a candidate a game can actually be resolved
        // *from* other than its own (see the Finder/RomCenter philosophy
        // note further below) — this index only still matters for that one
        // informational purpose now.
        //
        // Read from `dat.allMachineNames` (the *raw*, pre-layout-planning
        // machine list), not derived from `dat.games` here — real bug
        // found live by jensyleo (2026-08-04, Merged mode): see
        // `DATFile.allMachineNames`'s own doc comment for the exact
        // cross-game "steal" this caused (a clone's own still-unrenamed
        // archive, e.g. `sf2acca.zip`, read as *unclaimed* purely because
        // Merged mode's own `dat.games` excludes every clone by design —
        // reopening the door this check exists to keep shut).
        let allGameNames = dat.allMachineNames
        // GoodTools-vs-No-Intro name translation — jensyleo's own request
        // (2026-09-29), only ever active under `nameOnlyMatching` (a
        // GoodTools-tagged local name is exactly the kind of "trust the
        // file name" situation that toggle already exists for — see its
        // own doc comment on `match(...)`). Additive only: every
        // translated key is appended alongside whatever real, untranslated
        // keys `archiveNameIndex`/`nameIndex` already have, and only ever
        // added when `GoodToolsNameTranslator` resolves it against a name
        // that genuinely exists in this DAT — see `GoodToolsNameTranslator`'s
        // own doc comment for why this is deterministic table lookups, not
        // fuzzy/similarity guessing.
        if nameOnlyMatching {
            let normalizedGameNames = Dictionary(
                allGameNames.map { (GoodToolsNameTranslator.normalizedKey($0), $0) }, uniquingKeysWith: { first, _ in first }
            )
            for (rawKey, indices) in archiveNameIndex {
                for candidate in GoodToolsNameTranslator.candidateNames(forLocalName: rawKey) {
                    if let real = normalizedGameNames[GoodToolsNameTranslator.normalizedKey(candidate)] {
                        archiveNameIndex[real.lowercased(), default: []].append(contentsOf: indices)
                    }
                }
            }
            // No-Intro revision numbers and language groups — see
            // `NoIntroNameVariants`. The language-free index keeps only
            // names that stay unique once their language groups are removed.
            var withoutLanguages: [String: String?] = [:]
            for name in allGameNames {
                let key = GoodToolsNameTranslator.normalizedKey(NoIntroNameVariants.withoutLanguageGroups(name))
                withoutLanguages[key] = withoutLanguages[key] == nil ? .some(name) : .some(nil)
            }
            for (rawKey, indices) in archiveNameIndex where !allGameNames.contains(rawKey) {
                var candidates = [rawKey] + GoodToolsNameTranslator.candidateNames(forLocalName: rawKey)
                let plainCandidateCount = candidates.count
                candidates += candidates.compactMap(NoIntroNameVariants.numericRevision)
                for (position, candidate) in candidates.enumerated() {
                    let key = GoodToolsNameTranslator.normalizedKey(candidate)
                    let direct = normalizedGameNames[key]
                    let match = direct ?? (withoutLanguages[GoodToolsNameTranslator.normalizedKey(NoIntroNameVariants.withoutLanguageGroups(candidate))] ?? nil)
                    if let match, match.lowercased() != rawKey {
                        archiveNameIndex[match.lowercased(), default: []].append(contentsOf: indices)
                        // Matched only by dropping the language list or through a
                        // revision spelling ("Rev A" = "Rev 1"): the right game under
                        // an INCOMPLETE name — reported as needing a rename, not "Ok".
                        // (A GoodTools translation keeps being trusted as before.)
                        if direct == nil || position >= plainCandidateCount { approximateNameIndices.formUnion(indices) }
                        break
                    }
                }
            }
            let allRomNames = Set(dat.games.flatMap { $0.roms.map(\.name) })
            let normalizedRomNames = Dictionary(
                allRomNames.map { (GoodToolsNameTranslator.normalizedKey($0), $0) }, uniquingKeysWith: { first, _ in first }
            )
            // A compressed disc container (`.wbfs`, `.rvz`, `.ciso`…) carries the game's name but
            // never the DAT's raw-image extension (`.iso`): trusting names means trusting it too.
            var romNamesByBase: [String: [String]] = [:]
            for romName in allRomNames {
                romNamesByBase[Self.nameWithoutExtension(romName).lowercased(), default: []].append(romName)
            }
            for (rawKey, indices) in nameIndex {
                for candidate in GoodToolsNameTranslator.candidateFileNames(forRawFileName: rawKey) {
                    if let real = normalizedRomNames[GoodToolsNameTranslator.normalizedKey(candidate)] {
                        nameIndex[real, default: []].append(contentsOf: indices)
                    }
                }
                guard Self.sizeIncomparableExtensions.contains((rawKey as NSString).pathExtension.lowercased()) else { continue }
                for romName in romNamesByBase[Self.nameWithoutExtension(rawKey).lowercased()] ?? [] where romName != rawKey {
                    nameIndex[romName, default: []].append(contentsOf: indices)
                }
            }
        }
        // jensyleo's own philosophy directive (2026-08-05), after a real,
        // confusing live case: `ghouls copy.zip` (a duplicate) and unrelated
        // CPS1 titles sharing tiny hardware-PAL roms both fed a fallback
        // that hunted through *any* archive the DAT didn't recognize by
        // name for a rom that could plausibly belong to it — legitimate for
        // the one case it was built for (a user renamed a whole archive),
        // but it also let a single stray/shared rom quietly turn an
        // otherwise-absent game partially green. jensyleo's call: every
        // game's own roms may now ONLY ever come from that game's own
        // archive (matched by name) — a RomCenter/Finder-style rule, "what
        // you see is what gets evaluated," with no cross-archive guessing
        // at all, regardless of Rom merge mode or clone/parent
        // relationship. This is a deliberate loss of the old
        // "detect a renamed archive" feature, in exchange for eliminating
        // this entire class of confusing false-positive bugs. Every game is
        // therefore "strict" now — see `scopedCandidates`'s own doc comment
        // in `computePerGameCandidates`, below.

        // Phase 1 (parallel, read-only): scope each game's own roms down to
        // their candidate file indices. This is the expensive part on a
        // large DAT — per-rom hash-index lookups plus, for an
        // archive-organized scan, filtering every candidate against
        // `isInClaimedArchive` (string ops on a file's containing archive
        // name) — and it touches no shared mutable state between games, so
        // it's safe to split across cores. A real scan (two Neo-Geo/CPS1
        // MAME folders merged against the same ~400k-entry DAT) measured
        // this phase pegging a single core for over ten minutes; splitting
        // it across `cores - 1` workers (`HashingConcurrency`, the same
        // policy already used for hashing) cuts that roughly by the same
        // factor, since each game's own candidate computation is completely
        // independent of every other game's.
        let perGameCandidates = computePerGameCandidates(
            games: dat.games, hashedFiles: hashedFiles,
            crcIndex: crcIndex, md5Index: md5Index, sha1Index: sha1Index, sizeIndex: sizeIndex,
            crcIndexStripped: crcIndexStripped, md5IndexStripped: md5IndexStripped, sha1IndexStripped: sha1IndexStripped, sizeIndexStripped: sizeIndexStripped,
            archiveNameIndex: archiveNameIndex, nameIndex: nameIndex, isArchiveOrganized: isArchiveOrganized, allGameNames: allGameNames,
            isRecentlyScanned: isRecentlyScanned, nameOnlyMatching: nameOnlyMatching,
            onProgress: onProgress, cancellationFlag: cancellationFlag
        )

        // `computePerGameCandidates`'s own workers bail out early on
        // `cancellationFlag` (see its doc comment), but they can't `throw`
        // across `DispatchQueue.concurrentPerform` — this is where that
        // silent early exit actually turns into the real `CancellationError`
        // the rest of the app already knows how to handle.
        if cancellationFlag?.isCancelled == true { throw CancellationError() }
        try Task.checkCancellation()

        // Phase 2 (sequential, cheap): claim files against the precomputed
        // candidates, in the DAT's own game order — same first-come
        // priority `consumed` always relied on, just against candidate
        // lists that no longer need recomputing here. What's left in this
        // pass is only array indexing and enum comparisons, not string
        // work, so it stays fast even at MAME's full scale.
        var consumed = [Bool](repeating: false, count: hashedFiles.count)
        // Every file index already reported as `.hashMismatch` for some
        // rom's own expected slot — deliberately NOT folded into `consumed`
        // itself (see `.hashMismatch`'s own comment just below for why: if
        // this exact file coincidentally hash-matches some *other* rom, that
        // rom must still be free to claim it normally). But a corrupted
        // file's real hash matches nothing valid by definition, so in the
        // overwhelmingly common case nothing ever does claim it — and
        // without this, it silently reappeared a second time in the surplus
        // computation below as a ghost, confusingly labeled gray
        // "Unrecognized" right next to its own correct orange "Bad (hash
        // mismatch)" row. Real bug found live by jensyleo (2026-08-10,
        // DEVELOPER-NOTES.txt §9.2 scenario #8: corrupting one byte of a real rom).
        // `.foundElsewhere` is deliberately NOT tracked here — that file IS
        // legitimately, correctly a real duplicate rom sitting elsewhere, so
        // surfacing it in the surplus list with its own accurate
        // `requiredByGameDescription` is correct information, not a ghost.
        var reportedAsHashMismatch = Set<Int>()
        // Every archive URL a game's own roms actually got claimed from —
        // real bug found live by jensyleo (2026-08-05): `requiredByGameDescription`
        // below used to decide "is this surplus file secretly this game's
        // OWN archive, just an internal duplicate" purely by comparing
        // archive *names* (`sf2acc.zip`'s own name vs. the game named
        // `sf2acc`), which breaks the moment two genuinely different
        // physical archives share the same base name at different
        // paths — e.g. a duplicate `sfiii2.zip` placed in a different
        // subfolder than the real one. Recording the actual claimed URL(s)
        // per game here lets that check compare real paths instead of
        // names, so a same-named-but-different-path duplicate is correctly
        // recognized as a real duplicate (`.incorrect`/"Not needed here"),
        // not silently swallowed as if it were the game's own archive.
        var claimedArchiveURLsByGame: [String: Set<URL>] = [:]
        var gameResults: [GameMatchResult] = []
        gameResults.reserveCapacity(dat.games.count)
        for (game, romCandidates) in zip(dat.games, perGameCandidates) {
            // Runs on this call's own `Task`, unlike phase 1's
            // `DispatchQueue.concurrentPerform` workers above — safe to
            // check here. Checked every single game, not throttled: real
            // bug found live by jensyleo (2026-08-04, still broken after
            // the previous throttled-every-5000 attempt) — a *single*
            // pathologically expensive game (a hash-less/size-matched rom
            // whose candidate list happens to be huge, scanned linearly by
            // `matches(_:_:)` below) can itself take long enough that
            // skipping 4999 checks in between made this effectively
            // uninterruptible mid-game. `Task.checkCancellation()` is a
            // lock-free read, genuinely negligible next to any real
            // per-game work — no reason to throttle it here at all.
            try Task.checkCancellation()
            var romMatches: [RomMatch] = []
            romMatches.reserveCapacity(romCandidates.count)
            // `nodump` roms (real, confirmed live: MAME's own `sf2stt` set
            // declares both a hashless `nodump` placeholder — e.g. "prg
            // part 1.stt", size only, no crc/md5/sha1 — *and* a properly
            // hashed rom for the exact same byte region under a different
            // name, e.g. "ce91e-a") have no declared hash to narrow their
            // candidates by, so `candidateIndices` falls back to matching
            // *any* file of the right size. Processed in plain DAT order,
            // a `nodump` rom appearing before its hashed sibling would
            // claim that one available file for itself first — leaving
            // the sibling with nothing left to claim and reporting it
            // "missing" even though its own real hash was actually
            // present on disk, just claimed by the wrong (unverifiable)
            // rom slot. Processing every `nodump` rom last, within this
            // game only, guarantees every hash-verifiable rom gets first
            // pick of the files that could satisfy it.
            let orderedRomCandidates = romCandidates.filter { $0.rom.status != .nodump } + romCandidates.filter { $0.rom.status == .nodump }

            // Split into two passes over this one game's roms, rather than
            // deciding each rom's final status in a single pass. Pass A
            // only ever *claims* real files; pass B then classifies
            // whatever's left. The split exists because pass B's
            // `.foundElsewhere` branch needs one fact that isn't knowable
            // until every claim in this game has been attempted: whether
            // this game is genuinely present on disk at all (`gameOwnsRealFiles`).
            var resolvedStatuses = [RomMatchStatus?](repeating: nil, count: orderedRomCandidates.count)
            var isUnresolved = [Bool](repeating: false, count: orderedRomCandidates.count)
            var claimedAnyFile = false

            for (index, candidate) in orderedRomCandidates.enumerated() {
                let rom = candidate.rom
                // See `nameOnlyMatching`'s own doc comment on `match(...)`
                // above — this whole branch stands in for every hash-based
                // step below it, never falls through into them, and is a
                // total no-op (`nameOnlyMatching` defaults to `false`) for
                // every scan that doesn't explicitly opt in.
                if nameOnlyMatching {
                    if nameOnlyRequireSize, let nameMatchIndex = candidate.nameMatchIndex, !consumed[nameMatchIndex],
                       rom.size > 0, Self.isSizeComparable(hashedFiles[nameMatchIndex].file), ![0, 16, 64, 128, 512].contains(hashedFiles[nameMatchIndex].file.size - rom.size) {
                        // Right name, wrong size: a truncated/partial or different file.
                        resolvedStatuses[index] = .hashMismatch(hashedFiles[nameMatchIndex])
                        reportedAsHashMismatch.insert(nameMatchIndex)
                    } else if let nameMatchIndex = candidate.nameMatchIndex, !consumed[nameMatchIndex] {
                        consumed[nameMatchIndex] = true
                        let hashedFile = hashedFiles[nameMatchIndex]
                        // Same bookkeeping as the hash-verified branch below
                        // (see its own comment on `claimedArchiveURLsByGame`)
                        // — without this, a genuine duplicate of this exact
                        // archive placed in another ROM folder can never be
                        // recognized as "already satisfied elsewhere" by
                        // `requiredByGame`'s name-based fallback, since that
                        // fallback reads this same map.
                        if hashedFile.file.url.lastPathComponent != hashedFile.file.name {
                            claimedArchiveURLsByGame[game.name.lowercased(), default: []].insert(hashedFile.file.url)
                        }
                        // Trusting NAMES must not hide a wrong ROM name: for a console the
                        // ROM inside an archive carries the same name as the archive/game
                        // (only the extension differs). An entry whose name differs beyond
                        // letter case and extension is the right game under the wrong ROM
                        // name — reported as misnamed so it reads "Bad name" and the
                        // "Fix Misnamed ROMs Inside Their Archives…" action can rename it.
                        let isArchiveEntry = hashedFile.file.url.lastPathComponent != hashedFile.file.name
                        // A GoodTools-style name that translates to the DAT's rom name stays trusted.
                        let romKey = GoodToolsNameTranslator.normalizedKey(rom.name)
                        let isGoodToolsEquivalent = GoodToolsNameTranslator.candidateFileNames(forRawFileName: hashedFile.file.name)
                            .contains { GoodToolsNameTranslator.normalizedKey($0) == romKey }
                        let entryNameDiffers = isArchiveEntry && !isGoodToolsEquivalent
                            && Self.nameWithoutExtension(hashedFile.file.name).lowercased() != Self.nameWithoutExtension(rom.name).lowercased()
                        resolvedStatuses[index] = (approximateNameIndices.contains(nameMatchIndex) || entryNameDiffers)
                            ? .misnamed(hashedFile, viaHeaderStrip: false)
                            : .correct(hashedFile, viaHeaderStrip: false)
                        claimedAnyFile = true
                    } else {
                        resolvedStatuses[index] = .missing
                    }
                    continue
                }
                // Real bug found live by jensyleo (2026-09-13, "chasehq"/
                // "thndzone" PAL sets): several roms in one game can
                // legitimately declare the exact same content under
                // different names (the same PAL chip dumped once but wired
                // to N sockets, e.g. `pal20l8b-b52-17.ic16`/`.ic18`/`.ic53`/
                // `.ic55` all sharing one CRC) — every one of those roms
                // then has the SAME `scopedCandidates` list. Picking "the
                // first unconsumed candidate" (by index, ignoring name) let
                // rom `.ic18` claim the physical entry already correctly
                // named `.ic16` (because it happened to sort first), leaving
                // rom `.ic16` to claim the entry already correctly named
                // `.ic18` — a needless swap that reported both as
                // `.misnamed`. Worse, "Fix Misnamed ROMs…" then failed
                // outright: renaming `.ic16`'s entry to `.ic18` collided
                // with the entry ALSO scheduled to vacate that exact name,
                // since a plain add-then-remove can't perform a two-way
                // swap. Preferring a candidate whose entry name already
                // equals this rom's own declared name (when one is still
                // unconsumed) means an already-correctly-named entry always
                // self-claims first, so this ambiguity never arises unless
                // the archive itself is genuinely missing an entry.
                // Each tier below tries every NOT-recently-scanned candidate
                // before falling back to a recently-scanned one — see this
                // function's own `recentlyScannedPaths` doc comment. A tier
                // is skipped entirely (not just deprioritized) when
                // `recentlyScannedPaths` is empty, since `isRecentlyScanned`
                // is then all-`false` and both halves of each `??` pair
                // search the exact same candidates in the exact same
                // order — byte-for-byte the original behavior.
                if let matchIndex = candidate.scopedCandidates.first(where: { !consumed[$0] && !isRecentlyScanned[$0] && hashedFiles[$0].file.name == rom.name && matches(hashedFiles[$0], rom) })
                    ?? candidate.scopedCandidates.first(where: { !consumed[$0] && hashedFiles[$0].file.name == rom.name && matches(hashedFiles[$0], rom) })
                    ?? candidate.scopedCandidates.first(where: { !consumed[$0] && !isRecentlyScanned[$0] && matches(hashedFiles[$0], rom) })
                    ?? candidate.scopedCandidates.first(where: { !consumed[$0] && matches(hashedFiles[$0], rom) }) {
                    consumed[matchIndex] = true
                    let hashedFile = hashedFiles[matchIndex]
                    if hashedFile.file.url.lastPathComponent != hashedFile.file.name {
                        claimedArchiveURLsByGame[game.name.lowercased(), default: []].insert(hashedFile.file.url)
                    }
                    let viaHeaderStrip = matchKind(hashedFile, rom) == .stripped
                    // REVERTED (2026-09-10) — jensyleo's own live report:
                    // making this case-insensitive made the app DISPLAY a
                    // rom as "Correct"/matching the DAT's own declared name
                    // while the entry ON DISK still carried a different
                    // case than the DAT declares — masking a genuine,
                    // visible-in-the-zip difference instead of surfacing
                    // it. Restored to the original exact, case-SENSITIVE
                    // comparison pending his own explanation of what's
                    // actually supposed to happen here.
                    resolvedStatuses[index] = hashedFile.file.name == rom.name
                        ? .correct(hashedFile, viaHeaderStrip: viaHeaderStrip)
                        : .misnamed(hashedFile, viaHeaderStrip: viaHeaderStrip)
                    claimedAnyFile = true
                } else if rom.status == .nodump {
                    // A `nodump` rom's real content is, by the DAT's own
                    // declaration, unknown/unverifiable — MAME itself
                    // doesn't require it to run, and nothing on disk can
                    // ever "correctly" satisfy it. Once every real,
                    // hash-verifiable rom in this game has already had
                    // first pick above, an unclaimed `nodump` rom isn't a
                    // real problem to surface as "missing" (there's
                    // nothing the user could even do about it).
                    //
                    // Real case found live by jensyleo (2026-08-04):
                    // `gryzor`'s own `007766.20d.bin` — a nodump PAL with no
                    // hash and only a placeholder `size="1"`, so it can
                    // never satisfy `matches()` above even when the real
                    // dumped file is sitting right there in `gryzor.zip`.
                    // Before reporting nothing at all, check whether a file
                    // with this rom's exact name exists anywhere in this
                    // game's merged family of archives (`familyNameMatchIndex`
                    // — this game's own archive plus every clone folded into
                    // it under Merged, see `DATGame.mergedFamilyMachineNames`'s
                    // own doc comment) — if so, it has nowhere else it could
                    // possibly belong, so claim it as `.nodump` rather than
                    // leaving it to fall through every hash-keyed surplus
                    // lookup and read as plain "Unrecognized" (indistinguishable
                    // from genuine junk). Real case found live by jensyleo
                    // (2026-08-04): `contra` and every one of its clones
                    // (including `gryzor`) all redeclare the same undumped
                    // PAL `007766.20d.bin` identically — MAME's own
                    // convention for a chip nobody's dumped on any board
                    // revision — so the rom itself carries no marker
                    // pointing at any one clone, yet the user's real file for
                    // it sits in `gryzor.zip`, not `contra.zip`. If no such
                    // file exists anywhere in the family, there's still
                    // nothing to report — same as before.
                    if let familyIndex = candidate.familyNameMatchIndex, !consumed[familyIndex] {
                        consumed[familyIndex] = true
                        resolvedStatuses[index] = .nodump(hashedFiles[familyIndex])
                        claimedAnyFile = true
                    }
                    continue
                } else {
                    isUnresolved[index] = true
                }
            }

            // Does this game genuinely exist on disk — i.e. did *any* of
            // its own roms actually get claimed from its own archive above?
            // Real bug found live by
            // jensyleo (2026-08-04): a clone the user doesn't own at all
            // (e.g. `1943j` — no `1943j.zip` anywhere, its three genuinely
            // unique roms `bm01b.12d`/`bm02b.13d`/`bm03b.14d` present
            // nowhere in the scan) still showed up yellow/"Bad file name"
            // instead of plain missing, because its ~35 roms *shared with
            // its parent* are visibly sitting in the parent's own
            // `1943.zip` — so `.foundElsewhere` fired for every one of
            // them, pointing at an archive that belongs to a different
            // game entirely. That's a misreading of what `.foundElsewhere`
            // is for: it means "you have this game, but this particular
            // rom of it is filed in the wrong place" — a naming/layout
            // problem worth fixing. It does NOT mean "you don't have this
            // game, but some other game happens to contain roms it would
            // also need", which is just an ordinary absence. The
            // motivating NEOGEO case is on the right side of that line —
            // `mslug.zip` genuinely exists with its own roms claimed, and
            // only the shared BIOS roms live over in `neogeo.zip` — so it
            // still reports `.foundElsewhere` exactly as before. A
            // loose-file scan is exempted: with no archive identity at all
            // there's no such thing as "this game's own file", so
            // `.foundElsewhere` stays available there unconditionally (see
            // `doesNotDoubleMatchTheSameFile`'s own coverage of that case).
            let gameOwnsRealFiles = claimedAnyFile || !isArchiveOrganized

            for (index, candidate) in orderedRomCandidates.enumerated() where isUnresolved[index] {
                let rom = candidate.rom
                if let nameMatchIndex = candidate.nameMatchIndex, !matches(hashedFiles[nameMatchIndex], rom) {
                    // jensyleo's own definition (2026-08-04): checked before
                    // `.foundElsewhere` below — a file genuinely sitting in
                    // this rom's own expected slot (matched by name within
                    // this game's own scope), just with the wrong content,
                    // is a more specific, more actionable problem ("Bad" —
                    // this exact file is corrupt/wrong) than "the real
                    // content merely exists somewhere else". Never
                    // consumed — if this same file happens to coincidentally
                    // hash-match some *other* rom, that rom still claims it
                    // normally via the ordinary path above.
                    resolvedStatuses[index] = .hashMismatch(hashedFiles[nameMatchIndex])
                    reportedAsHashMismatch.insert(nameMatchIndex)
                } else if let elsewhereIndex = candidate.hashVerifiedCandidates.first(where: { index in
                    guard matches(hashedFiles[index], rom) else { return false }
                    // Either this game genuinely exists on disk (so a rom of
                    // it filed elsewhere is a real layout problem), or the
                    // content is sitting in an archive that belongs to *no*
                    // DAT game at all — the signature of a whole archive the
                    // user renamed, which could plausibly be this very game.
                    // Content found only inside *another real game's* archive,
                    // for a game that owns nothing itself, is neither: that's
                    // the `1943j` case above, an ordinary absence.
                    return gameOwnsRealFiles || !isInClaimedArchive(index, hashedFiles: hashedFiles, allGameNames: allGameNames)
                }) {
                    // jensyleo's own rule (2026-08-04): when a rom is
                    // missing from the game's own archive, but the app can
                    // see its real content elsewhere in this same scan,
                    // that's a location/naming problem rather than a true
                    // absence — the case that first surfaced it being a
                    // fully intact NEOGEO collection (every game's own
                    // archive plus one shared `neogeo.zip` BIOS) reporting
                    // every dependent game incomplete, purely because
                    // Un-merged's self-containment rule above correctly
                    // refuses to *claim* a rom sitting in another archive.
                    // Gated on `gameOwnsRealFiles` — see its own comment
                    // for the clone-you-don't-own bug that gate fixes.
                    // Checked against the hash-verified unrestricted pool
                    // while ignoring `consumed`: purely informational,
                    // never a claim, so it can't steal a file from
                    // whichever game genuinely owns it, and doesn't care
                    // whether that owner has been processed yet.
                    resolvedStatuses[index] = .foundElsewhere(hashedFiles[elsewhereIndex])
                } else {
                    resolvedStatuses[index] = .missing
                }
            }

            for (index, candidate) in orderedRomCandidates.enumerated() {
                guard let status = resolvedStatuses[index] else { continue }
                romMatches.append(RomMatch(rom: candidate.rom, status: status))
            }
            gameResults.append(GameMatchResult(game: game, matches: romMatches))
        }

        // Real case found live by jensyleo (2026-08-04): under Split, a
        // clone's own expected rom list deliberately excludes every rom it
        // shares with its parent (`mergeName != nil` — see
        // `MAMESetLayoutPlanner`'s own doc comment; Split expects those to
        // live *only* in the parent's own archive). A user's actual
        // `sf2acc.zip`, however, often still physically contains that
        // shared content too (it's a real, valid rom — just not one Split
        // currently asks *this* archive for) — with nothing in Split's own
        // per-archive scoping ever looking inside `sf2acc.zip` for `sf2ce`'s
        // roms (archives are scoped strictly by name), it was reported as
        // plain gray "Unrecognized" — indistinguishable from genuine random
        // junk, when it's actually known, correct content the DAT declares
        // for a *different* game/mode. `romsByHash` below is the DAT's own
        // full rom list (every game, unfiltered by which are still
        // unconsumed) indexed by whichever hash each rom declares, purely
        // for this one classification — never consulted anywhere a file
        // could actually be *claimed*, so it can't reopen the cross-game
        // "steal" problem the rest of this file guards against.
        let romsByHash = indexRomsByHash(dat.games)
        // Name-based counterpart to `romsByHash` above, used ONLY as a
        // fallback when `nameOnlyMatching` is on — jensyleo's own report
        // (2026-09-29): a NES rom he'd deliberately trusted by name (its
        // real, on-disk hash genuinely doesn't match what the DAT
        // declares — the whole reason `nameOnlyMatching` exists at all)
        // got correctly claimed as `.correct` for its OWN slot by name,
        // but a second, identical COPY of that exact file dropped in a
        // different ROM folder (a real, common workflow: copying a
        // handful of favorites into a "SELECTED" folder) showed up gray/
        // unrecognized instead of "Not needed here (required by X)" — the
        // surplus classifier (`requiredByGame` below) only ever looks
        // leftover files up by HASH, and this file's hash was never going
        // to be in `romsByHash` in the first place; that's precisely why
        // its own primary copy needed name-only matching to be
        // recognized at all. Without this, `nameOnlyMatching` only ever
        // helped a file's FIRST/primary copy — every further duplicate of
        // it was invisible to the one classification path that still
        // only trusts hashes.
        let romsByName = nameOnlyMatching ? indexRomsByName(dat.games) : [:]
        // jensyleo's own real incident (2026-09-19): which hashes each game
        // ALREADY has genuinely satisfied — see `SurplusFile
        // .requiredByGameConfirmedRedundant`'s own doc comment for the full
        // incident. Built from `gameResults` (already fully resolved by this
        // point, right above) rather than from `hashedFiles` directly, so it
        // reflects each rom's actual real status (a `.missing`/
        // `.hashMismatch` rom contributes nothing here, even if some
        // unrelated file elsewhere happens to share its declared hash by
        // coincidence).
        var satisfiedHashesByGameName: [String: Set<String>] = [:]
        for result in gameResults {
            var hashes: Set<String> = []
            for match in result.matches {
                let satisfiedFile: HashedFile?
                switch match.status {
                case .correct(let f, _), .misnamed(let f, _), .nodump(let f):
                    satisfiedFile = f
                // `.foundElsewhere` is deliberately EXCLUDED — real bug
                // found live by jensyleo (2026-09-19), confirmed directly
                // against the persisted database: it never claims/consumes
                // a file (see `RomMatchStatus.foundElsewhere`'s own doc
                // comment), so the SAME unclaimed loose file that becomes a
                // `SurplusFile` can ALSO independently satisfy some OTHER
                // game's `.foundElsewhere` check for the identical hash —
                // a real widely-shared hardware chip rom (`315-6146.bin`,
                // declared by hundreds of DAT machines) produced a
                // `.foundElsewhere` row for "18wheelr" pointing at the
                // EXACT SAME physical file that was also flagged as a
                // "required by 18wheelr" surplus copy — the file was
                // effectively confirming itself as safely redundant, a
                // circular, self-referential "yes" with no independent
                // second copy behind it at all.
                case .foundElsewhere, .hashMismatch, .missing:
                    satisfiedFile = nil
                }
                guard let satisfiedFile else { continue }
                hashes.formUnion([satisfiedFile.hash.crc32, satisfiedFile.hash.md5, satisfiedFile.hash.sha1].compactMap { $0 })
            }
            satisfiedHashesByGameName[result.game.name.lowercased(), default: []].formUnion(hashes)
        }
        var gamesByName: [String: DATGame] = [:]
        for game in dat.games where gamesByName[game.name.lowercased()] == nil {
            gamesByName[game.name.lowercased()] = game
        }
        // Every distinct name any DAT rom declares `nodump` — a `nodump` rom
        // has no hash at all, so `romsByHash` above can never recognize a
        // leftover copy of one; this is the name-only equivalent, purely for
        // this one classification (never consulted anywhere a file could
        // actually be *claimed* — same guarantee `romsByHash` already gives).
        // Real case found live by jensyleo (2026-08-04): `contra` (and its
        // whole merged clone family, including `gryzor`) all redeclare the
        // same undumped PAL, `007766.20d.bin`, and the user's actual
        // collection has TWO physical copies of that 1-byte placeholder —
        // one in `contra.zip` (which alone satisfies the one deduped
        // requirement) and one in `gryzor.zip`, left over with nothing to
        // claim it. That leftover copy is still known, documented content
        // (the DAT explicitly names this exact nodump slot), just
        // unverifiable and no longer needed here — reporting it as plain
        // gray "Unrecognized" would be indistinguishable from genuine junk.
        let nodumpRomNames = Set(dat.games.lazy.flatMap(\.roms).filter { $0.status == .nodump }.map { $0.name.lowercased() })
        var owningGameByIndex: [Int: DATGame] = [:]
        let unclaimedForSurplus = hashedFiles.indices.filter { !consumed[$0] && !reportedAsHashMismatch.contains($0) }
        // jensyleo's own report (2026-09-19): the fix above (only trusting
        // `.correct`/`.misnamed`/`.nodump` as "the owner genuinely has it")
        // broke a DIFFERENT, already-working case — several physical
        // copies of the SAME archive (`naomi.zip`/`naomi2.zip`/`naomigd.zip`
        // copy-pasted into more than one folder), where the shared content
        // is a hardware chip rom some UNRELATED game happens to declare
        // FIRST in the DAT (see `indexRomsByHash`'s own first-game-wins
        // doc comment) — that unrelated game never has a real archive
        // anywhere, so it can never "confirm" anything via
        // `satisfiedHashesByGameName`, even though the duplication here is
        // completely real and obvious: the EXACT SAME hash sitting in
        // MULTIPLE physically distinct, unclaimed files at once. This
        // tracks that directly — independent of which DAT game nominally
        // "owns" the hash — first occurrence (in `hashedFiles`'s own
        // already-established stable order) is the keeper, every other
        // physically distinct file sharing that hash is a confirmed,
        // genuine duplicate of it.
        var firstUnclaimedIndexByHash: [String: Int] = [:]
        var duplicateAmongSurplusIndices = Set<Int>()
        for index in unclaimedForSurplus {
            let file = hashedFiles[index]
            // Placeholder CRCs (hash skipped / corrupt archive) are not content: never a duplicate key.
            let keys = [file.hash.crc32, file.hash.md5, file.hash.sha1].compactMap { $0 }.filter { $0 != CollectionHasher.skippedMarker && $0 != CollectionHasher.corruptMarker }
            guard !keys.isEmpty else { continue }
            if let firstIndex = keys.compactMap({ firstUnclaimedIndexByHash[$0] }).first, hashedFiles[firstIndex].file.url != file.file.url {
                duplicateAmongSurplusIndices.insert(index)
                continue
            }
            for key in keys where firstUnclaimedIndexByHash[key] == nil {
                firstUnclaimedIndexByHash[key] = index
            }
        }
        var surplusFiles = unclaimedForSurplus.map { index -> SurplusFile in
            let file = hashedFiles[index]
            let ownerResult = requiredByGame(
                for: file, gamesByName: gamesByName, romsByHash: romsByHash, romsByName: romsByName,
                claimedArchiveURLsByGame: claimedArchiveURLsByGame, satisfiedHashesByGameName: satisfiedHashesByGameName
            )
            let owner = ownerResult?.game
            if let owner { owningGameByIndex[index] = owner }
            let requiredBy = owner?.description
            let requiredByMachineName = owner?.name
            // The "genuine duplicate among surplus files" signal only ever
            // matters once there's a recognized owner to begin with — a
            // file nobody's DAT declares anything about is `.unknownFile`/
            // "Remove Useless Files…" territory regardless of how many
            // identical unrecognized copies exist, never this "Remove
            // Redundant" path.
            // Keep these two separate — see `SurplusFile.requiredByGameOwnerSatisfiedElsewhere`'s
            // doc comment: only `ownerSatisfiedElsewhere` (situation A) means
            // the owner genuinely already has real content; the broader
            // `requiredByConfirmedRedundant` (A or B) additionally covers
            // "duplicate among unclaimed surplus files" (situation B), which
            // is only safe to delete for a whole, directly-usable unit
            // (an entire archive or CHD), never a loose fragment.
            let ownerSatisfiedElsewhere = owner != nil && (ownerResult?.confirmedRedundant ?? false)
            let requiredByConfirmedRedundant = ownerSatisfiedElsewhere || (owner != nil && duplicateAmongSurplusIndices.contains(index))
            let matchesNodumpName = requiredBy == nil && nodumpRomNames.contains(file.file.name.lowercased())
            // Per-file (not the scan-wide `isArchiveOrganized` flag) — a
            // loose file's own URL *is* the file itself, so its last path
            // component always equals its own name; an archive entry's URL
            // is the containing zip, whose last path component is the
            // archive's own filename, never the entry's. `allGameNames`
            // (not `dat.games`) — same reasoning as `isInClaimedArchive`
            // above: a real clone archive (e.g. `sf2acca.zip`) must still
            // read as "known" under Merged mode, even though `dat.games`
            // itself excludes that clone by design there.
            let isInArchive = file.file.url.lastPathComponent != file.file.name
            let archiveBaseName = file.file.url.deletingPathExtension().lastPathComponent.lowercased()
            let isInKnownArchive = isInArchive && allGameNames.contains(archiveBaseName)
            return SurplusFile(
                file: file, requiredByGameDescription: requiredBy, requiredByGameMachineName: requiredByMachineName,
                requiredByGameConfirmedRedundant: requiredByConfirmedRedundant,
                requiredByGameOwnerSatisfiedElsewhere: ownerSatisfiedElsewhere,
                matchesNodumpRomName: matchesNodumpName, isInKnownArchive: isInKnownArchive
            )
        }
        annotateMisnamedArchives(
            &surplusFiles, hashedFiles: hashedFiles, owningGameByIndex: owningGameByIndex,
            unclaimedIndices: unclaimedForSurplus,
            allGameNames: allGameNames, claimedArchiveURLsByGame: claimedArchiveURLsByGame,
            games: dat.games
        )
        annotateCTRSerialSuggestions(&surplusFiles, dat: dat, allGameNames: allGameNames)
        if let nameSimilarityThreshold {
            // Real, display-cased names (`dat.games`), never
            // `allGameNames` (already lowercased, and the wrong casing to
            // rename a file TO) — a suggestion feeds straight into
            // `RebuildPlanner.planRepair`'s own rename target.
            //
            // jensyleo's own report (2026-09-30), found live against a
            // genuine NES collection at a 50% threshold: with only 2 of 3
            // ROM folders configured, "Pictionary (U).zip" got suggested as
            // "Dirty Harry (USA)" (53%), "Asterix (E).zip" as
            // "Castelian (Europe)" (50%) — confidently wrong identifications
            // of a DIFFERENT game, not merely a close variant of the right
            // one. jensyleo's own framing: no threshold value fixes this by
            // itself — the matcher needs to recognize this SHAPE of
            // conflict (a name-only guess whose own CONTENT contradicts it)
            // regardless of how the threshold is tuned. A rom's declared
            // SIZE is exactly that second, independent signal: two
            // genuinely different NES games essentially never share the
            // same byte size by coincidence, so a suggestion whose
            // candidate's own declared size doesn't match this file's real
            // size is discarded outright, never surfaced at all — the same
            // "no suggestion is safer than a wrong one" principle
            // `SimilarNameSuggester`'s own doc comment already states for
            // low-confidence cases in general, now enforced by CONTENT
            // evidence rather than only by the confidence number.
            var candidateSizesByName: [String: Int64] = [:]
            for game in dat.games {
                candidateSizesByName[game.name.lowercased(), default: 0] += game.roms.reduce(0) { $0 + $1.size }
            }
            annotateSimilarNameSurplusFiles(
                &surplusFiles, candidateNames: dat.games.map(\.name), threshold: nameSimilarityThreshold,
                claimedArchiveURLsByGame: claimedArchiveURLsByGame, candidateSizesByName: candidateSizesByName,
                allGameNames: allGameNames
            )
        }
        return MatchReport(games: gameResults, surplusFiles: surplusFiles)
    }

    /// How much of an archive must belong to one single game before that
    /// archive is called that game's set under a wrong filename: **60%**.
    ///
    /// jensyleo originally proposed 50% and then raised it themselves
    /// (2026-08-06) on spotting the hole in it: at exactly half, an archive
    /// split evenly between two games satisfies "at least half" for BOTH, and
    /// whichever one a dictionary happened to yield first would win — an
    /// arbitrary, unexplainable answer of exactly the kind this whole
    /// area has been cleaned of.
    ///
    /// 60% closes that structurally rather than by luck: **two games can
    /// never both clear it**, since that would take 120% of one archive
    /// between them. So a qualifying game is always unique, with no
    /// tie-breaking rule needed anywhere (see `annotateMisnamedArchives`,
    /// which is written as a filter rather than a `max` to keep that visible).
    /// It also leaves real headroom — a genuinely renamed archive is normally
    /// at or near 100% (the live case that prompted this was 38 of 38 files),
    /// so 60% costs nothing in practice while ruling out coincidence.
    ///
    /// A useful property that falls out of this for free, confirmed as
    /// intended by jensyleo (2026-08-06): **genuinely unknown junk is never
    /// proposed as a rename.** The tally only counts files whose hash matches
    /// a real DAT rom, so a screenshot/readme/backup contributes zero and can
    /// never push any game to the bar — an archive full of them has an empty
    /// tally and simply stays unknown. That matters, because suggesting a
    /// rename there would invite a user to rename junk into a real game's set
    /// name. Pinned by `MisnamedArchiveTests`'s own junk test rather than left
    /// to luck.
    ///
    /// **Measured against the GAME's own roms, not the archive's files** —
    /// jensyleo's own choice (2026-08-11) among the alternatives this doc
    /// comment used to list, after confirming it's "la mejor opción": the
    /// denominator is `game.roms.count` (how many roms the candidate game
    /// declares in total), never `positions.count` (how many files happen to
    /// sit in this particular archive). This directly fixes the false
    /// negative the file-count version had: a nearly-complete 38-rom set that
    /// also picked up a dozen junk files used to read 38/50 = 76%... which
    /// actually would've passed — the REAL failure mode was the opposite, an
    /// archive holding a game's two tiny shared PALs plus one huge stranger
    /// (2 of the game's, say, 20 total roms, but 2 of only 3 files in this
    /// particular archive) used to read 2/3 = 67% by file-count and wrongly
    /// qualify; measured against the game's own 20 roms it's 2/20 = 10% and
    /// correctly fails. Junk sitting alongside a real set no longer dilutes
    /// anything, because it was never in the denominator to begin with.
    ///
    /// Trade-off accepted along with this: the "two games can never both
    /// qualify" guarantee the file-count version had (60% × 2 > 100% of one
    /// archive) no longer holds mathematically, since two different games'
    /// rom counts are independent numbers — a game with exactly 5 roms fully
    /// present alongside a different game's exactly 5 roms fully present in
    /// the same 10-file archive would both read 100%. `annotateMisnamedArchives`'s
    /// own `qualifying.count == 1` check still catches this: a real tie is
    /// simply no longer *provably impossible*, but it's still never handed to
    /// an arbitrary winner — this is why that check stayed a `filter` and not
    /// a `max` even now that the tidy proof no longer applies to it.
    /// Text sheets that describe a disc image's tracks rather than hold game data.
    static let discDescriptorExtensions: Set<String> = ["cue", "gdi"]

    /// Fallback for `annotateMisnamedArchives` when ownership by a single game decides nothing: a
    /// track shared by several releases (the same audio track on the USA and Europe discs) is
    /// handed to just one of them, splitting the archive's count between games. Here every file
    /// counts for EVERY game that declares its hash, and a game is returned only when the archive
    /// holds all of its content (`.cue`/`.gdi` aside) and no other game is complete too — a
    /// parent/clone pair that both fit is a tie, never a guess.
    private static func soleCompleteGame(among files: [HashedFile], games: [DATGame], gamesByHash: inout [String: [DATGame]]?) -> DATGame? {
        if gamesByHash == nil {
            var index: [String: [DATGame]] = [:]
            for game in games {
                for rom in game.roms { if let crc = rom.crc?.lowercased() { index[crc, default: []].append(game) } }
            }
            gamesByHash = index
        }
        guard let index = gamesByHash else { return nil }
        var matchedByGame: [String: (game: DATGame, hashes: Set<String>)] = [:]
        for file in files {
            guard let crc = file.hash.crc32?.lowercased() else { continue }
            for game in index[crc] ?? [] {
                matchedByGame[game.name, default: (game, [])].hashes.insert(crc)
            }
        }
        let complete = matchedByGame.values.filter { entry in
            let content = entry.game.roms.filter { !discDescriptorExtensions.contains(($0.name as NSString).pathExtension.lowercased()) }
            let wanted = Set(content.compactMap { $0.crc?.lowercased() })
            return !content.isEmpty && content.count == wanted.count && wanted.isSubset(of: entry.hashes)
        }
        return complete.count == 1 ? complete.first?.game : nil
    }

    /// Number in a "(Track N)" marker, `nil` when the name has none.
    private static func trackNumber(in name: String) -> Int? {
        guard let range = name.range(of: #"\(Track (\d+)\)"#, options: [.regularExpression, .caseInsensitive]) else { return nil }
        return Int(name[range].filter(\.isNumber))
    }

    /// For name-only matching of a multi-file game: the one entry of the game's own archive that
    /// stands for `rom` — same extension, and when several roms share it, the same track number.
    /// An entry already named exactly like a DIFFERENT rom of the game is never borrowed.
    private static func pairedEntryIndex(
        for rom: DATRom, in game: DATGame, ownArchiveIndices: Set<Int>, hashedFiles: [HashedFile], isMacJunk: (Int) -> Bool
    ) -> Int? {
        let ext = (rom.name as NSString).pathExtension.lowercased()
        let otherNames = Set(game.roms.filter { $0.name != rom.name }.map(\.name))
        let sameExtRoms = game.roms.filter { ($0.name as NSString).pathExtension.lowercased() == ext }
        let files = ownArchiveIndices.sorted().filter {
            !isMacJunk($0) && (hashedFiles[$0].file.name as NSString).pathExtension.lowercased() == ext && !otherNames.contains(hashedFiles[$0].file.name)
        }
        if sameExtRoms.count == 1 { return files.count == 1 ? files[0] : nil }
        guard let wanted = trackNumber(in: rom.name) else { return nil }
        let byTrack = files.filter { trackNumber(in: hashedFiles[$0].file.name) == wanted }
        return byTrack.count == 1 ? byTrack[0] : nil
    }

    private static func meetsMisnamedThreshold(matching matchingRomCount: Int, outOfGameOwnRomCount gameOwnRomCount: Int) -> Bool {
        guard gameOwnRomCount > 0 else { return false }
        // 60%, integer-only so there's no floating-point boundary fuzz:
        // matching/total >= 3/5  ⇔  matching * 5 >= total * 3
        return matchingRomCount * 5 >= gameOwnRomCount * 3
    }

    /// Fills in `SurplusFile.misnamedArchiveForGameName` — see that field's
    /// own doc comment for jensyleo's criterion and the reasoning behind both
    /// of its halves, and `meetsMisnamedThreshold` for why the bar is 60%.
    ///
    /// Runs per archive rather than per file, because "at least half of this
    /// archive's files belong to one game" is inherently an archive-level
    /// question that the per-file pass above cannot answer on its own.
    private static func annotateMisnamedArchives(
        _ surplusFiles: inout [SurplusFile],
        hashedFiles: [HashedFile],
        owningGameByIndex: [Int: DATGame],
        unclaimedIndices: [Int],
        allGameNames: Set<String>,
        claimedArchiveURLsByGame: [String: Set<URL>],
        games: [DATGame]
    ) {
        var gamesByHash: [String: [DATGame]]?
        // Only archives whose own base name matches NO DAT machine are
        // candidates: a correctly-named archive is never "misnamed", and one
        // named after a *different* real machine is a different problem
        // entirely (it's that machine's archive, holding wrong content) —
        // never silently re-attributed to whichever game its contents match.
        var positionsByArchive: [URL: [Int]] = [:]
        var archivesNamedAfterAGame: Set<URL> = []
        for (position, index) in unclaimedIndices.enumerated() {
            let file = hashedFiles[index].file
            // A loose file is its own "container": it is only a rename
            // candidate for a single-ROM game (checked below), so a lone
            // `.z64`/`.bin` whose content is a known game but whose name
            // isn't can be fixed without being inside a .zip.
            let isLoose = file.url.lastPathComponent == file.name
            if isLoose, let owner = owningGameByIndex[index], owner.roms.count != 1 { continue }
            let base = file.url.deletingPathExtension().lastPathComponent.lowercased()
            // An archive named after a DIFFERENT real game is only a rename
            // candidate when its content clearly belongs to a game that has no
            // archive of its own yet (checked per archive below) — e.g. a
            // "Game (USA).zip" holding the Europe dump.
            if allGameNames.contains(base) { archivesNamedAfterAGame.insert(file.url) }
            positionsByArchive[file.url, default: []].append(position)
        }

        for (archiveURL, positions) in positionsByArchive {
            var fileCountByGameName: [String: Int] = [:]
            var gamesByLowercasedName: [String: DATGame] = [:]
            for position in positions {
                guard let owner = owningGameByIndex[unclaimedIndices[position]] else { continue }
                let key = owner.name.lowercased()
                fileCountByGameName[key, default: 0] += 1
                gamesByLowercasedName[key] = owner
            }
            // Measured against each candidate game's OWN rom count, not this
            // archive's file count — see `meetsMisnamedThreshold`'s own doc
            // comment for jensyleo's reasoning (2026-08-11). Written as a
            // filter, not `max(by:)`: two games qualifying simultaneously is
            // no longer mathematically impossible under this measure (see
            // that same doc comment), but a filter still means a genuine tie
            // is caught by the `qualifying.count == 1` check below rather
            // than handed to whichever one a dictionary happened to yield
            // first.
            let qualifying = fileCountByGameName.filter { key, matchingRomCount in
                guard let game = gamesByLowercasedName[key] else { return false }
                // A disc's `.cue`/`.gdi` is a text sheet derived from the tracks, and dumpers'
                // copies rarely match the DAT's byte for byte. The hash-verified tracks are what
                // identify the game, so the sheet is left out of the count (kept when it is all
                // the game has).
                let contentRomCount = game.roms.filter { !Self.discDescriptorExtensions.contains(($0.name as NSString).pathExtension.lowercased()) }.count
                return meetsMisnamedThreshold(matching: matchingRomCount, outOfGameOwnRomCount: contentRomCount > 0 ? contentRomCount : game.roms.count)
            }
            var topGameName: String
            var topGame: DATGame
            if qualifying.count == 1, let (name, _) = qualifying.first, let game = gamesByLowercasedName[name] {
                topGameName = name
                topGame = game
            } else if qualifying.isEmpty,
                      let shared = Self.soleCompleteGame(
                          among: positions.map { hashedFiles[unclaimedIndices[$0]] }, games: games, gamesByHash: &gamesByHash
                      ) {
                topGameName = shared.name.lowercased()
                topGame = shared
            } else { continue }
            if archivesNamedAfterAGame.contains(archiveURL) {
                let ownName = archiveURL.deletingPathExtension().lastPathComponent.lowercased()
                // Never when the archive already legitimately holds its own game.
                // Single-ROM games only (consoles): a multi-ROM set name (MAME)
                // is a deliberate identity, never re-attributed from content.
                guard topGame.roms.count == 1, topGameName != ownName, (claimedArchiveURLsByGame[topGameName] ?? []).isEmpty,
                      !(claimedArchiveURLsByGame[ownName] ?? []).contains(archiveURL) else { continue }
            }
            // jensyleo's own explicit rule (2026-09-30): "Asi sea
            // duplicado... los fix de nombre y cualquier otro deben
            // aplicar sin problema, nunca. Esto tambien aplica para
            // MAME" — this USED to also require `topGame` to own no real
            // archive anywhere else in the scan before flagging this
            // wrongly-named one as "misnamed for `topGame`", on the
            // reasoning that a game already claimed elsewhere needed no
            // further rename offered for a spare copy. That reasoning no
            // longer holds: a genuinely misnamed DUPLICATE is exactly as
            // fixable as a misnamed PRIMARY copy — `RebuildPlanner
            // .planRepair`'s own shared `occupiedPaths` collision guard
            // (keyed by full path, not bare filename) already prevents
            // this rename from ever colliding with `topGame`'s real
            // archive elsewhere, since renaming THIS container only ever
            // targets a path inside ITS OWN folder. Being "already
            // satisfied elsewhere" must never again mean "un-fixable
            // here" — only a genuine path collision (handled downstream)
            // should ever block it.
            for position in positions {
                // jensyleo's own report (2026-09-19): this reconstruction
                // dropped `requiredByGameMachineName`/
                // `requiredByGameConfirmedRedundant` back to their default
                // `nil`/`false` — genuinely duplicated archives
                // (`naomi.zip`/`naomi2.zip`/`naomigd.zip` copy-pasted into
                // several folders) stopped reading as confirmed-redundant
                // the moment this SAME archive also happened to qualify as
                // a misnamed one, since this was the only place in the
                // whole matcher still constructing a `SurplusFile` field by
                // field instead of copying `existing` in full. Every field
                // now carries over from `existing` except the one this
                // function actually means to change.
                let existing = surplusFiles[position]
                surplusFiles[position] = SurplusFile(
                    file: existing.file,
                    requiredByGameDescription: existing.requiredByGameDescription,
                    requiredByGameMachineName: existing.requiredByGameMachineName,
                    requiredByGameConfirmedRedundant: existing.requiredByGameConfirmedRedundant,
                    requiredByGameOwnerSatisfiedElsewhere: existing.requiredByGameOwnerSatisfiedElsewhere,
                    matchesNodumpRomName: existing.matchesNodumpRomName,
                    isInKnownArchive: existing.isInKnownArchive,
                    misnamedArchiveForGameName: topGame.name
                )
            }
        }
    }

    /// Fills in `SurplusFile.similarNameSuggestion` — jensyleo's own request
    /// (2026-09-29), only ever run when the caller passes a non-nil
    /// `nameSimilarityThreshold` to `match(...)` (opt-in per system —
    /// `LibraryViewModel` only ever does this for a system with
    /// `RomSystem.similarNameFixEnabled` on, and never for a MAME-style one
    /// at all — see that field's own doc comment for why).
    ///
    /// Unlike `annotateMisnamedArchives` above, this has NO content
    /// evidence behind it whatsoever — it runs on every surplus file that
    /// still has neither a `requiredByGameDescription` (recognized by hash)
    /// nor a `misnamedArchiveForGameName` (recognized by a qualifying
    /// majority of its own content) after every other pass has already had
    /// its say, and suggests a rename purely because the file's own name
    /// happens to closely resemble a real DAT game name. See
    /// `SimilarNameSuggester`'s own doc comment for why this is a genuine
    /// guess, surfaced only as a "Fix Mismatched Files"/"Fix Misnamed ROMs
    /// Inside Their Archives…" suggestion the user must explicitly confirm,
    /// never applied on its own.
    /// A suggestion's candidate's own DECLARED size may differ from this
    /// file's real size by at most this many bytes before the suggestion is
    /// discarded outright — see `annotateSimilarNameSurplusFiles`'s own
    /// call-site doc comment for the real, live-found conflict this guards
    /// against. `512` — not `0` — because the local file may still carry a
    /// copier header the DAT's own declared size never counted (the widest
    /// header this codebase knows about, `HeaderSkipRule.copier512`, is
    /// exactly 512 bytes; a genuinely different game is never merely a few
    /// hundred bytes off from the right one).
    private static let similarNameSuggestionSizeTolerance: Int64 = 512

    /// Disc-image containers that store a game compressed or sparsely, so their
    /// size can never equal the full-disc size a Redump DAT declares (a `.wbfs`
    /// of a 4.7 GB Wii disc is a different size by design). Size comparisons
    /// against the DAT are meaningless for these and are skipped.
    static let sizeIncomparableExtensions: Set<String> = ["wbfs", "rvz", "wia", "ciso", "gcz", "nkit", "nfs", "cso", "zso", "nsz", "xcz"]

    private static func isSizeComparable(_ file: ScannedFile) -> Bool {
        // "Game.nkit.iso" / "Game.nkit.gcz" carry the container marker before the last extension.
        let parts = file.name.lowercased().split(separator: ".").dropFirst().map(String.init)
        return !parts.contains { sizeIncomparableExtensions.contains($0) }
    }

    /// A trimmed 3DS dump hashes differently from the DAT's full-size image, so
    /// it can never match by content; its header's product code still names the
    /// game exactly. Suggests the DAT game carrying that serial, narrowed by the
    /// declared image size, and only when that leaves one unambiguous
    /// candidate (or exactly one plain, non-revision/demo release).
    private static func annotateCTRSerialSuggestions(_ surplusFiles: inout [SurplusFile], dat: DATFile, allGameNames: Set<String>) {
        var gamesBySerial: [String: [DATGame]] = [:]
        for game in dat.games {
            if let serial = game.roms.first?.serial, serial.hasPrefix("CTR-") { gamesBySerial[serial, default: []].append(game) }
        }
        guard !gamesBySerial.isEmpty else { return }
        for (position, existing) in surplusFiles.enumerated() {
            guard existing.requiredByGameDescription == nil, existing.misnamedArchiveForGameName == nil, existing.similarNameSuggestion == nil else { continue }
            let url = existing.file.file.url
            guard NintendoCTRHeader.isCartridgeDump(url), url.lastPathComponent == existing.file.file.name,
                  !allGameNames.contains(url.deletingPathExtension().lastPathComponent.lowercased()),
                  let header = NintendoCTRHeader.read(url: url), var candidates = gamesBySerial[header.productCode] else { continue }
            let sameImage = candidates.filter { $0.roms.reduce(0) { $0 + $1.size } == header.imageSize }
            if !sameImage.isEmpty { candidates = sameImage }
            if candidates.count > 1 {
                let plain = candidates.filter { game in !["(rev", "(demo", "(kiosk", "(beta", "(proto"].contains { game.name.lowercased().contains($0) } }
                guard plain.count == 1 else { continue }
                candidates = plain
            }
            guard let game = candidates.first, candidates.count == 1 else { continue }
            surplusFiles[position] = SurplusFile(
                file: existing.file,
                requiredByGameDescription: existing.requiredByGameDescription,
                requiredByGameMachineName: existing.requiredByGameMachineName,
                requiredByGameConfirmedRedundant: existing.requiredByGameConfirmedRedundant,
                requiredByGameOwnerSatisfiedElsewhere: existing.requiredByGameOwnerSatisfiedElsewhere,
                matchesNodumpRomName: existing.matchesNodumpRomName,
                isInKnownArchive: existing.isInKnownArchive,
                misnamedArchiveForGameName: existing.misnamedArchiveForGameName,
                similarNameSuggestion: SimilarNameSuggestion(suggestedName: game.name, confidence: 1.0)
            )
        }
    }

    private static func annotateSimilarNameSurplusFiles(
        _ surplusFiles: inout [SurplusFile], candidateNames: [String], threshold: Double,
        claimedArchiveURLsByGame: [String: Set<URL>], candidateSizesByName: [String: Int64],
        allGameNames: Set<String>
    ) {
        for (position, existing) in surplusFiles.enumerated() {
            guard existing.requiredByGameDescription == nil, existing.misnamedArchiveForGameName == nil, existing.similarNameSuggestion == nil else { continue }
            let file = existing.file.file
            // Never suggest renaming a macOS AppleDouble sidecar ("._Game.gba")
            // to a game's name — real incident (2026-10-13, GBA): accepting
            // that suggestion renamed the 305-byte sidecar inside a zip to
            // "Metroid Fusion (USA).gba", leaving the real ROM misnamed.
            guard !file.name.hasPrefix("._"), !file.effectiveEntryPath.hasPrefix("__MACOSX/") else { continue }
            // An archive's own base name (extension-free, e.g. "Contra
            // (Usa)" from "Contra (Usa).zip") for a real archive; a loose
            // file's own full name (extension included — `bestMatch`
            // strips it itself) otherwise.
            let localName = file.url.lastPathComponent != file.name
                ? file.url.deletingPathExtension().lastPathComponent
                : file.name
            // jensyleo's own report (2026-09-30), found live: a whole
            // ARCHIVE already named exactly right ("Bump 'n' Jump (USA).zip",
            // matching the DAT's own declared game name) but whose actual
            // CONTENT doesn't hash-verify (a different/bad dump under an
            // otherwise-correct name) still got a "Possible match: Bump 'n'
            // Jump (USA) (100%)" suggestion — a self-match against its own,
            // already-correct name. Fix then correctly reported "Nothing to
            // fix" (there's genuinely no rename to make), but the Info
            // column kept advertising a "match" as if something were
            // actionable — the exact "the log says one thing, the panel
            // says another" confusion jensyleo flagged. `annotateMisnamedArchives`
            // above already excludes this shape for its own, deterministic
            // suggestions (`!allGameNames.contains(base)`); this fuzzy path
            // needs the identical guard, for the identical reason: a name
            // that's already exactly a real DAT game's own name is a
            // content problem (wrong/bad dump), never a naming one, so it's
            // never worth suggesting a "match" for at all.
            guard !allGameNames.contains(localName.lowercased()) else { continue }
            // Only names whose declared size fits this file are candidates —
            // the best-scoring name overall may be a different-size dump of
            // the same title (e.g. a 32 MB retail vs a 64 MB debug ROM), which
            // would hide a perfectly good size-compatible match.
            let sizeCompatibleNames = candidateNames.filter { name in
                guard isSizeComparable(file) else { return true }
                guard let candidateSize = candidateSizesByName[name.lowercased()] else { return true }
                return abs(candidateSize - file.size) <= similarNameSuggestionSizeTolerance
            }
            guard let suggestion = SimilarNameSuggester.bestMatch(
                forLocalName: localName, candidateNames: sizeCompatibleNames, threshold: threshold,
                // jensyleo's own request (2026-09-29): when more than one
                // real DAT name is a close enough match, prefer whichever
                // one doesn't already have a real archive present in this
                // scan — same "already satisfied" signal
                // `annotateMisnamedArchives` above already uses for the
                // exact same reason (never re-attribute content toward a
                // game that already has its own real copy).
                isAvailable: { (claimedArchiveURLsByGame[$0.lowercased()] ?? []).isEmpty }
            ) else { continue }
            // jensyleo's own report (2026-09-30): a NAME-only guess can
            // still be a confidently wrong GAME — see this function's own
            // call-site doc comment for the real "Pictionary → Dirty Harry"
            // /"Asterix → Castelian" case this closes. Two genuinely
            // different games essentially never share a byte size by
            // coincidence, so requiring the candidate's own declared size
            // to actually match this file's real size (within a copier-
            // header's worth of slack) rejects a wrong-game guess
            // regardless of how textually close its name happened to be —
            // independent of, and in addition to, the confidence threshold.
            if isSizeComparable(file), let candidateSize = candidateSizesByName[suggestion.suggestedName.lowercased()],
               abs(candidateSize - file.size) > similarNameSuggestionSizeTolerance {
                continue
            }
            surplusFiles[position] = SurplusFile(
                file: existing.file,
                requiredByGameDescription: existing.requiredByGameDescription,
                requiredByGameMachineName: existing.requiredByGameMachineName,
                requiredByGameConfirmedRedundant: existing.requiredByGameConfirmedRedundant,
                requiredByGameOwnerSatisfiedElsewhere: existing.requiredByGameOwnerSatisfiedElsewhere,
                matchesNodumpRomName: existing.matchesNodumpRomName,
                isInKnownArchive: existing.isInKnownArchive,
                misnamedArchiveForGameName: existing.misnamedArchiveForGameName,
                similarNameSuggestion: suggestion
            )
        }
    }

    /// One game's roms, each paired with its scoped candidate file indices
    /// — everything phase 1 above can compute before any file gets claimed.
    /// `hashVerifiedCandidates` is the *unrestricted* (no archive scoping
    /// at all) candidate pool, deliberately excluding the plain size-only
    /// fallback tier `scopedCandidates` still allows (see
    /// `candidateIndices`'s own `allowSizeOnlyFallback` doc comment for the
    /// real cross-game-steal bug this avoids) — consulted whenever
    /// `scopedCandidates` fails to claim a rom, to report `.foundElsewhere`
    /// instead of a true `.missing` (see `RomMatchStatus.foundElsewhere`'s
    /// own doc comment; this applies to every game, not only strict ones).
    /// `nameMatchIndex` is a file within this game's own scope (own
    /// archive, or itself if loose) whose *entry name* matches this rom's
    /// declared name, regardless of hash — the only way to detect
    /// `.hashMismatch` ("Bad"). `familyNameMatchIndex` is the same by-name
    /// lookup, scoped to every archive in `game.mergedFamilyMachineNames`
    /// (this game's own name plus every clone folded into it under Merged —
    /// see that field's own doc comment) rather than just this game's own
    /// archive. Consulted only for an unclaimed `nodump` rom (see
    /// `ROMMatcher.match`'s own nodump-claim logic): such a rom is often
    /// redeclared identically by every member of a merged family, with no
    /// per-rom marker at all pointing at which clone's archive the user's
    /// real dumped file happens to sit in.
    private typealias GameCandidates = [(rom: DATRom, scopedCandidates: [Int], hashVerifiedCandidates: [Int], nameMatchIndex: Int?, familyNameMatchIndex: Int?)]

    /// Computes `GameCandidates` for every game, split across
    /// `HashingConcurrency.workerCount(for:)` worker threads via
    /// `DispatchQueue.concurrentPerform` — a synchronous parallel-for,
    /// deliberately not `async`/`TaskGroup`-based so `ROMMatcher.match`'s
    /// existing synchronous signature (and every one of its many existing
    /// call sites, across the app and ~150 Core tests) doesn't need to
    /// change. Each worker writes only to the disjoint slice of `games` it
    /// was assigned (`chunked`, same splitting helper `CollectionHasher`
    /// already uses), through an `UnsafeMutableBufferPointer` rather than
    /// the `[GameCandidates]` array directly — concurrent writes to
    /// non-overlapping indices of the same backing storage are memory-safe,
    /// but Swift's normal `Array` capture-by-closure `Sendable` checking
    /// can't see that the index ranges never overlap; the raw buffer
    /// pointer sidesteps that without giving up the safety property itself.
    private static func computePerGameCandidates(
        games: [DATGame], hashedFiles: [HashedFile],
        crcIndex: [String: [Int]], md5Index: [String: [Int]], sha1Index: [String: [Int]], sizeIndex: [Int64: [Int]],
        crcIndexStripped: [String: [Int]], md5IndexStripped: [String: [Int]], sha1IndexStripped: [String: [Int]], sizeIndexStripped: [Int64: [Int]],
        archiveNameIndex: [String: [Int]], nameIndex: [String: [Int]], isArchiveOrganized: Bool, allGameNames: Set<String>,
        isRecentlyScanned: [Bool], nameOnlyMatching: Bool,
        onProgress: (@Sendable (Int, Int) -> Void)?,
        cancellationFlag: CancellationFlag?
    ) -> [GameCandidates] {
        // macOS AppleDouble sidecars ("._Game.gba", "__MACOSX/…") are never a
        // ROM. Real bug found live (2026-10-13, GBA): with "Ignore CRC/hash
        // verification" on, a zip holding the real ROM plus its "._" sidecar
        // had BOTH translate to the same DAT name, the sidecar sorted first,
        // and the game read "Correct" off a 305-byte junk file while the
        // real ROM was reported as surplus.
        @Sendable func isMacJunk(_ index: Int) -> Bool {
            let file = hashedFiles[index].file
            return file.name.hasPrefix("._") || file.effectiveEntryPath.hasPrefix("__MACOSX/") || file.name == ".DS_Store"
        }
        // A multi-file game kept loose in a folder named like the game (`Game (USA)/Game (USA).cue`
        // + `.bin`) owns those files. Without this, a collection that also holds archives
        // (`isArchiveOrganized`) left every such game "missing": loose files only stood in for a
        // single-ROM game's archive, so a disc folder next to `.7z` files was never claimed.
        let looseFilesByFolderName: [String: [Int]] = {
            var result: [String: [Int]] = [:]
            for (offset, hashed) in hashedFiles.enumerated() where hashed.file.url.lastPathComponent == hashed.file.name {
                result[hashed.file.url.deletingLastPathComponent().lastPathComponent.lowercased(), default: []].append(offset)
            }
            return result
        }()
        let allGameNamesLowercased = Set(allGameNames.map { $0.lowercased() })
        @Sendable func candidates(for game: DATGame) -> GameCandidates {
            // Loose files only ever stand in for a single-ROM game's archive.
            let singleRom = game.roms.count == 1
            @Sendable func isEligible(_ index: Int) -> Bool {
                if isMacJunk(index) { return false }
                let file = hashedFiles[index].file
                if file.url.lastPathComponent != file.name { return true }
                // A container itself (empty/unreadable archive) is never the ROM.
                let ext = file.url.pathExtension.lowercased()
                return singleRom && ext != "zip" && ext != "7z"
            }
            let ownFolderIndices = singleRom ? [] : (looseFilesByFolderName[game.name.lowercased()] ?? []).filter { !isMacJunk($0) }
            var ownArchiveIndices = Set(primaryArchiveIndices((archiveNameIndex[game.name.lowercased()] ?? []).filter(isEligible), hashedFiles: hashedFiles, isRecentlyScanned: isRecentlyScanned, game: game)).union(ownFolderIndices)
            // A single-ROM game with no archive of its own, whose exact content sits in an archive
            // named like NO game of the DAT ("God of War.7z" holding the DAT's "God of War (USA).iso"):
            // that archive is this game under a wrong name, so it can be fixed. Only under "Ignore
            // CRC/hash verification" (console collections); an archive named like another game is
            // never taken.
            if nameOnlyMatching, isArchiveOrganized, ownArchiveIndices.isEmpty, singleRom, let rom = game.roms.first {
                let verified = candidateIndices(
                    for: rom,
                    crcIndex: crcIndex, md5Index: md5Index, sha1Index: sha1Index, sizeIndex: sizeIndex,
                    crcIndexStripped: crcIndexStripped, md5IndexStripped: md5IndexStripped, sha1IndexStripped: sha1IndexStripped, sizeIndexStripped: sizeIndexStripped,
                    allowSizeOnlyFallback: false
                )
                if let orphan = verified.first(where: { index in
                    let file = hashedFiles[index].file
                    guard file.url.lastPathComponent != file.name, !isMacJunk(index) else { return false }
                    return !allGameNamesLowercased.contains(file.url.deletingPathExtension().lastPathComponent.lowercased())
                }) {
                    ownArchiveIndices.insert(orphan)
                }
            }
            // Every archive belonging to this merged family (already
            // lowercased — see `DATGame.mergedFamilyMachineNames`'s own doc
            // comment) — empty for Split/Non-merged, where it's simply never
            // consulted (`familyNameMatchIndex` below only matters for a
            // `nodump` rom's claim logic).
            let familyArchiveIndices = Set(game.mergedFamilyMachineNames.flatMap { primaryArchiveIndices((archiveNameIndex[$0] ?? []).filter(isEligible), hashedFiles: hashedFiles, isRecentlyScanned: isRecentlyScanned, game: game) })
            let perRom = game.roms.map { rom -> (rom: DATRom, candidates: [Int], hashVerifiedCandidates: [Int], nameMatchIndex: Int?, familyNameMatchIndex: Int?) in
                let candidates = candidateIndices(
                    for: rom,
                    crcIndex: crcIndex, md5Index: md5Index, sha1Index: sha1Index, sizeIndex: sizeIndex,
                    crcIndexStripped: crcIndexStripped, md5IndexStripped: md5IndexStripped, sha1IndexStripped: sha1IndexStripped, sizeIndexStripped: sizeIndexStripped
                )
                // For `.foundElsewhere`'s own unrestricted, whole-scan
                // lookup only — deliberately excludes the size-only
                // fallback tier `candidates` above still allows (see
                // `candidateIndices`'s own `allowSizeOnlyFallback` doc
                // comment for the real bug this fixes).
                let hashVerifiedCandidates = candidateIndices(
                    for: rom,
                    crcIndex: crcIndex, md5Index: md5Index, sha1Index: sha1Index, sizeIndex: sizeIndex,
                    crcIndexStripped: crcIndexStripped, md5IndexStripped: md5IndexStripped, sha1IndexStripped: sha1IndexStripped, sizeIndexStripped: sizeIndexStripped,
                    allowSizeOnlyFallback: false
                )
                let nameMatches = (nameIndex[rom.name] ?? []).filter { !isMacJunk($0) }
                // A name match whose content ALSO hash-verifies beats one that
                // merely shares the name.
                let hashVerifiedSet = Set(hashVerifiedCandidates)
                let preferredNameMatches = nameMatches.filter { hashVerifiedSet.contains($0) } + nameMatches.filter { !hashVerifiedSet.contains($0) }
                var nameMatchIndex: Int? = isArchiveOrganized
                    ? preferredNameMatches.first { ownArchiveIndices.contains($0) }
                    : preferredNameMatches.first
                // jensyleo's own report (2026-09-30) — "Trust file names"
                // (`nameOnlyMatching`) is meant to mean exactly that per its
                // own doc comment ("no valide ni el CRC ni el hash, que
                // solo revise los nombres"), but for a SINGLE-rom game
                // (the overwhelming majority of console dumps — one game,
                // one archive, one file) it still silently fell back to
                // requiring the ENTRY's own internal name to ALSO match the
                // DAT's declared rom name exactly. A real, live case:
                // "BattleCity (Japan) (En).zip" — the ARCHIVE already
                // renamed to match the DAT exactly — held one entry named
                // "BattleCity (Ja).nes" (a legacy/GoodTools-style internal
                // name, no translation table entry for it) — trusted by
                // name at the ARCHIVE level already, yet still reported
                // "Unknown game" because the one entry inside didn't ALSO
                // match by name. For a single-rom game there is zero
                // ambiguity about which file the one declared rom refers
                // to — the archive's own name already identified the game,
                // and it holds exactly one file — so trusting it needs no
                // separate entry-name match at all. Guarded to exactly
                // ONE candidate file in the archive (`ownArchiveIndices
                // .count == 1`) specifically to avoid ever guessing which
                // of SEVERAL entries is the "right" one when there's
                // genuine ambiguity — multi-rom archives are entirely
                // unaffected by this fallback and still require each
                // entry's own name to match, exactly as before.
                // A save/patch/artwork file named after the game (`Game.srm`
                // beside `Game.sfc`) is never the ROM: with the ROM absent it
                // would otherwise read as the game's one correct file.
                if nameOnlyMatching, nameMatchIndex == nil,
                   game.roms.count == 1, ownArchiveIndices.count == 1,
                   let only = ownArchiveIndices.first,
                   !(ForeignProgramFiles.isCompanionExtension((hashedFiles[only].file.name as NSString).pathExtension)
                     && (hashedFiles[only].file.name as NSString).pathExtension.lowercased() != (rom.name as NSString).pathExtension.lowercased()) {
                    nameMatchIndex = only
                }
                // The same trust for a game of SEVERAL files (a disc: `.cue` + `.bin`
                // tracks): the archive's name identified the game, so each of its roms
                // is paired with the entry of the same extension — or, when several
                // share it, the one carrying the same track number. Only ever an
                // unambiguous pairing; a name that differs is then reported misnamed
                // (below) so the entry can be renamed, never silently ignored.
                if nameOnlyMatching, nameMatchIndex == nil, isArchiveOrganized, game.roms.count > 1,
                   let paired = Self.pairedEntryIndex(for: rom, in: game, ownArchiveIndices: ownArchiveIndices, hashedFiles: hashedFiles, isMacJunk: isMacJunk) {
                    nameMatchIndex = paired
                }
                // "Ignore hash verification" trusts NAMES, but when this game's
                // own archive holds a file whose content ALSO verifies, that
                // file is the one — never a different file that merely carries
                // the expected name (e.g. a small junk entry renamed to it).
                if nameOnlyMatching, isArchiveOrganized,
                   let verified = hashVerifiedCandidates.first(where: { ownArchiveIndices.contains($0) }) {
                    nameMatchIndex = verified
                }
                let familyNameMatchIndex: Int? = {
                    guard isArchiveOrganized, !familyArchiveIndices.isEmpty else { return nil }
                    return nameMatches.first { familyArchiveIndices.contains($0) }
                }()
                return (rom, candidates, hashVerifiedCandidates, nameMatchIndex, familyNameMatchIndex)
            }

            // jensyleo's own Finder/RomCenter philosophy directive
            // (2026-08-05): a game's roms may ONLY ever be claimed from that
            // game's own archive (matched by name) — never from some other,
            // unrecognized archive the DAT doesn't name for it, no matter
            // how many of its roms that archive could technically explain.
            // This replaces an earlier, more permissive "renamed-whole-
            // archive" fallback that hunted through unclaimed archives for
            // plausible content — real, confusing bugs kept surfacing from
            // it (a duplicated archive's stray shared rom quietly claimed
            // by a totally unrelated, otherwise fully-absent game; see this
            // file's git history around 2026-08-05 for the specifics). A
            // rom that's missing from this game's own archive but visibly
            // exists somewhere else in the scan still surfaces via
            // `.foundElsewhere` below (informational only, never claims) —
            // this only removes the ability to silently treat that "somewhere
            // else" as if it were this game's own file.
            return perRom.map { rom, candidates, hashVerifiedCandidates, nameMatchIndex, familyNameMatchIndex in
                let scopedCandidates = isArchiveOrganized ? candidates.filter { ownArchiveIndices.contains($0) } : candidates
                return (rom, scopedCandidates, hashVerifiedCandidates, nameMatchIndex, familyNameMatchIndex)
            }
        }

        // Reuses `ScanProgressCounter` (already shared by `FileHasher`/
        // `CollectionHasher`) instead of a second, hand-rolled lock+throttle
        // counter — found duplicated during a 2026-08-18 code audit; same
        // ~200-updates-across-the-whole-run throttling this used to
        // reimplement locally.
        let progressCounter = onProgress.map { callback in
            ScanProgressCounter(total: games.count) { progress in callback(progress.completed, progress.total) }
        }
        @Sendable func reportProgress() {
            progressCounter?.increment()
        }
        // jensyleo's own report (2026-09-19): the matching phase "feels"
        // slow even when it finishes quickly — `ScanProgressCounter` never
        // calls back until its OWN first throttled increment (roughly
        // `total / 200` games in), so the UI has nothing but a fixed
        // "Comparing against the database…" spinner with no numbers for
        // that entire opening stretch. Reporting the real total up front,
        // at 0 completed, switches the UI to a genuine "0 of N" progress
        // bar the instant matching starts, instead of leaving it
        // indistinguishable from a hang until the first real tick lands.
        onProgress?(0, games.count)

        // Checked before *every* game, not throttled — real bug found live
        // by jensyleo (2026-08-04): an earlier version only checked every
        // 500 games, which still ran to full completion regardless of when
        // Cancel was pressed. Reading a lock-protected `Bool` is genuinely
        // negligible next to `candidates(for:)`'s own real work (multiple
        // dictionary lookups plus, for an archive-organized scan, string
        // ops per candidate) — there's no actual performance reason to
        // throttle this at all, only a wrong assumption that it needed to
        // be cheap like `reportProgress()`'s UI callback throttling above
        // (a real cross-thread `Task` hop, unlike this). Bails out of
        // *this worker's own* remaining slice only — leftover entries in
        // `results` simply stay at their initial empty value, which is
        // fine, since `match()` discards the whole result and throws once
        // it sees the flag set.
        // An explicitly `@Sendable`-typed closure, not a plain local `func`
        // — `DispatchQueue.concurrentPerform`'s closure below is itself
        // `@Sendable`, and capturing a local function (never `@Sendable`
        // by default) inside it is a real Swift 6 strict-concurrency
        // warning, even though `cancellationFlag` (a lock-backed
        // `CancellationFlag`) is genuinely safe to read from any thread.
        // 2026-08-13 cleanup pass, no behavior change.
        let isCancelled: @Sendable (Int) -> Bool = { _ in
            cancellationFlag?.isCancelled ?? false
        }

        let workerCount = HashingConcurrency.workerCount(for: games.count)
        guard games.count > 1, workerCount > 1 else {
            var results: [GameCandidates] = []
            results.reserveCapacity(games.count)
            for (index, game) in games.enumerated() {
                if isCancelled(index) { break }
                results.append(candidates(for: game))
                reportProgress()
            }
            return results
        }

        var results = [GameCandidates](repeating: [], count: games.count)
        let chunkSize = (games.count + workerCount - 1) / workerCount
        results.withUnsafeMutableBufferPointer { buffer in
            // `UnsafeMutableBufferPointer` isn't itself `Sendable` (Swift has
            // no way to know its writes below never overlap between
            // workers), so it's boxed to cross into the `@Sendable` closure
            // explicitly — `@unchecked` because the actual safety guarantee
            // (each `chunkIndex` only ever touches its own disjoint
            // `start..<end` slice) is what this whole function's doc comment
            // already establishes, not something the type system can verify
            // on its own.
            let box = UncheckedSendableBox(buffer)
            DispatchQueue.concurrentPerform(iterations: workerCount) { chunkIndex in
                let start = chunkIndex * chunkSize
                guard start < games.count else { return }
                let end = min(start + chunkSize, games.count)
                for i in start..<end {
                    if isCancelled(i) { return }
                    box.value[i] = candidates(for: games[i])
                    reportProgress()
                }
            }
        }
        return results
    }

    /// Wraps a value that's actually safe to share across threads in this
    /// one specific, hand-verified way, but whose type doesn't itself
    /// conform to `Sendable` — see `computePerGameCandidates`'s only use.
    private struct UncheckedSendableBox<Value>: @unchecked Sendable {
        let value: Value
        init(_ value: Value) { self.value = value }
    }

    /// Prefers the most selective declared hash (CRC, then MD5, then SHA1)
    /// so the candidate bucket is as small as possible; falls back to
    /// indexing by size alone for the rare ROM that declares no hash (or
    /// whose declared hash simply isn't found anywhere in this scan at
    /// all). Each tier combines a file's raw identity with its
    /// header-stripped one (if any) — whichever one exists for a given
    /// file.
    ///
    /// `allowSizeOnlyFallback` — real bug found live by jensyleo
    /// (2026-08-04): the final size-only tier is *never* actually reliable
    /// content verification, just "same size, coincidentally" — safe
    /// enough for `scopedCandidates` (still filtered down afterward to
    /// this game's own archive, or an *unclaimed* one, by `computePerGameCandidates`'s
    /// own archive-scoping) but genuinely dangerous for `.foundElsewhere`'s
    /// own unrestricted, whole-scan lookup, which deliberately ignores
    /// archive-claim status entirely. A game whose real archive is simply
    /// absent (the overwhelmingly common case for a large, mostly-unowned
    /// system folder) has every declared-hash lookup come up empty, so
    /// this always fell through to the size-only tier — meaning `hundreds`
    /// of unrelated games with a common rom size (e.g. many turn-of-the-80s
    /// arcade titles sharing 32768/65536-byte program ROMs) all
    /// "coincidentally" resolved to whatever *one* real archive happened
    /// to contain a same-sized file, all reporting `.foundElsewhere`
    /// pointing at it — resurrecting the exact cross-game "steal" problem
    /// `isInClaimedArchive`/`allGameNames` above was built to prevent in
    /// the first place. `false` here means: only a real, verified
    /// crc/md5/sha1 match may ever satisfy `.foundElsewhere` — never a
    /// bare size coincidence across the entire scan.
    private static func candidateIndices(
        for rom: DATRom,
        crcIndex: [String: [Int]], md5Index: [String: [Int]], sha1Index: [String: [Int]], sizeIndex: [Int64: [Int]],
        crcIndexStripped: [String: [Int]], md5IndexStripped: [String: [Int]], sha1IndexStripped: [String: [Int]], sizeIndexStripped: [Int64: [Int]],
        allowSizeOnlyFallback: Bool = true
    ) -> [Int] {
        if let crc = rom.crc {
            let combined = uniqued((crcIndex[crc] ?? []) + (crcIndexStripped[crc] ?? []))
            if !combined.isEmpty { return combined }
        }
        if let md5 = rom.md5 {
            let combined = uniqued((md5Index[md5] ?? []) + (md5IndexStripped[md5] ?? []))
            if !combined.isEmpty { return combined }
        }
        if let sha1 = rom.sha1 {
            let combined = uniqued((sha1Index[sha1] ?? []) + (sha1IndexStripped[sha1] ?? []))
            if !combined.isEmpty { return combined }
        }
        guard allowSizeOnlyFallback else { return [] }
        return uniqued((sizeIndex[rom.size] ?? []) + (sizeIndexStripped[rom.size] ?? []))
    }

    /// Whether a hashed file lives inside a zip archive whose own name
    /// matches some real DAT game — a loose (non-archive) file is never
    /// "claimed" this way, since there's no archive identity to check.
    private static func isInClaimedArchive(_ index: Int, hashedFiles: [HashedFile], allGameNames: Set<String>) -> Bool {
        let file = hashedFiles[index].file
        guard file.url.lastPathComponent != file.name else { return false }
        let archiveName = file.url.deletingPathExtension().lastPathComponent.lowercased()
        return allGameNames.contains(archiveName)
    }

    /// Every rom the DAT declares, across every game, keyed by whichever
    /// hash(es) it declares — deliberately unfiltered by merge mode/status,
    /// so a rom Split excluded from some clone's own expected list (because
    /// it's inherited from the parent) is still found here under whichever
    /// game *does* still declare it plainly. First-game-wins on a
    /// collision (several unrelated machines, or a whole clone family,
    /// legitimately sharing one hardware rom) — good enough for a
    /// "this content is recognized, here's *a* place it's needed" message;
    /// not meant to enumerate every game that could use it.
    private static func indexRomsByHash(_ games: [DATGame]) -> [String: DATGame] {
        var result: [String: DATGame] = [:]
        for game in games {
            for rom in game.roms {
                for key in [rom.crc, rom.md5, rom.sha1].compactMap({ $0 }) {
                    if result[key] == nil { result[key] = game }
                }
            }
        }
        return result
    }

    /// Same shape as `indexRomsByHash` above, keyed by the rom's own
    /// declared NAME (lowercased) instead — see `romsByName`'s own call
    /// site doc comment for why this exists at all (a `nameOnlyMatching`-
    /// only fallback for recognizing a genuine duplicate of a
    /// hash-mismatched-but-name-trusted file).
    private static func indexRomsByName(_ games: [DATGame]) -> [String: DATGame] {
        var result: [String: DATGame] = [:]
        for game in games {
            for rom in game.roms {
                let key = rom.name.lowercased()
                if result[key] == nil { result[key] = game }
            }
        }
        return result
    }

    /// The DAT game that actually declares this leftover file's content, if
    /// any — see `indexRomsByHash`'s own doc comment and this file's own
    /// `surplusFiles` computation for why an unclaimed file can still be
    /// genuinely recognized content, just not one anything currently asks
    /// *this* archive for.
    ///
    /// Real bug found live by jensyleo (2026-08-04): a genuine *duplicate*
    /// inside a game's own archive (e.g. `qsound_hle.zip` physically
    /// containing `dl-1425.bin` twice — one copy legitimately claimed, the
    /// second left over) also hash-matches this same rom in `romsByHash` —
    /// reporting "Not needed here (required by QSound (HLE))" for a file
    /// sitting right there inside QSound (HLE)'s own archive, "required
    /// by" QSound (HLE) itself, makes no sense: it's needed *here*, it's
    /// just a second copy nothing else claims. Checked directly against
    /// the file's own containing archive's own game (`gamesByName`, looked
    /// up by name rather than trusting `indexRomsByHash`'s first-match-wins
    /// choice — a rom several unrelated games legitimately share, like this
    /// QSound chip audio ROM, could easily have that pick a *different*
    /// game than this exact archive's own, which wouldn't catch the
    /// duplicate at all) — only a rom this file's own game does *not*
    /// itself also declare is ever worth reporting as belonging elsewhere.
    ///
    /// Second real bug found live by jensyleo (2026-08-05, same class):
    /// the "own archive" check above used to be purely *name*-based
    /// (`ownArchiveGameName`, derived only from the file's path) — correct
    /// for the `qsound_hle.zip` case (one archive, a real duplicate rom
    /// inside it), but wrong once two genuinely different physical
    /// archives can share the same base name at different paths (now
    /// possible after `FolderScanner`'s own depth limit permits a
    /// same-named archive to sit in more than one scanned subfolder — real
    /// case: a duplicate `sfiii2.zip` placed inside a `BATOCERA` subfolder,
    /// distinct from the real `sfiii2.zip` ROMMatcher already claimed
    /// elsewhere). `claimedArchiveURLsByGame` fixes this by comparing the
    /// exact claimed *path*, not just the name — a same-named-but-different-
    /// path duplicate is no longer silently swallowed as if it were the
    /// game's own archive; it correctly reports "Not needed here (required
    /// by …)" instead.
    /// Returns the whole `DATGame` (not just its description) so callers can
    /// also read its machine name — needed to tell a user the correct
    /// filename for a misnamed archive (see
    /// `SurplusFile.misnamedArchiveForGameName`).
    private static func requiredByGame(
        for file: HashedFile, gamesByName: [String: DATGame], romsByHash: [String: DATGame], romsByName: [String: DATGame],
        claimedArchiveURLsByGame: [String: Set<URL>], satisfiedHashesByGameName: [String: Set<String>]
    ) -> (game: DATGame, confirmedRedundant: Bool)? {
        // macOS sidecars ("._x", "__MACOSX/…", ".DS_Store") are never a game's
        // content, however much their name resembles one — they stay plain
        // unknown files so "Remove Useless Files…" can delete them.
        if file.file.name.hasPrefix("._") || file.file.effectiveEntryPath.hasPrefix("__MACOSX/") || file.file.name == ".DS_Store" { return nil }
        // Also the content's converted identity (a copier header stripped, an
        // N64 `.n64`/`.v64` put back in `.z64` order): with "Ignore CRC/hash
        // verification" on, such a file is never claimed by hash, but it should
        // still be RECOGNIZED as the game it is instead of reading "unknown".
        var fileHashes = [file.hash.crc32, file.hash.md5, file.hash.sha1].compactMap { $0 }
        if let converted = file.headerStripped?.hash {
            fileHashes += [converted.crc32, converted.md5, converted.sha1].compactMap { $0 }
        }
        let isArchiveEntry = file.file.url.lastPathComponent != file.file.name
        if isArchiveEntry {
            let ownArchiveGameName = file.file.url.deletingPathExtension().lastPathComponent.lowercased()
            // Both conditions matter, not just one: `claimedArchiveURLsByGame`
            // alone (checked first, cheaply) rules out the wrong-*path*
            // case (2026-08-05's `sfiii2.zip` bug — a different physical
            // archive that merely shares this one's base name). `ownHashes`
            // (the original 2026-08-04 check) still rules out the
            // wrong-*content* case: `sf2acc.zip` genuinely IS the claimed
            // archive for the clone "sf2acc", but a rom sitting in it that
            // hash-matches its Split-mode *parent* `sf2ce` instead of
            // anything `sf2acc` itself declares must still be attributed to
            // `sf2ce`, not silently swallowed just because the archive
            // itself happens to be "sf2acc"'s own.
            if let ownGame = gamesByName[ownArchiveGameName], claimedArchiveURLsByGame[ownArchiveGameName]?.contains(file.file.url) == true {
                let ownHashes = Set(ownGame.roms.flatMap { [$0.crc, $0.md5, $0.sha1].compactMap { $0 } })
                if fileHashes.contains(where: ownHashes.contains) { return nil }
            }
        }
        for key in fileHashes {
            if let game = romsByHash[key] {
                // See `SurplusFile.requiredByGameConfirmedRedundant`'s own
                // doc comment: `game` is who the DAT says this content
                // belongs to, completely independent of whether `game`
                // actually has it satisfied anywhere real yet. Only when
                // `game`'s own claim of THIS exact hash is already
                // genuinely satisfied elsewhere does this file count as a
                // confirmed, safe-to-remove spare copy.
                let confirmedRedundant = satisfiedHashesByGameName[game.name.lowercased()]?.contains(key) ?? false
                return (game, confirmedRedundant)
            }
        }
        // Name-based fallback — only ever populated (`romsByName` non-empty)
        // under `nameOnlyMatching`. See `romsByName`'s own call-site doc
        // comment: a genuine duplicate of a hash-mismatched-but-name-trusted
        // file has NOTHING in `romsByHash` to find at all (that mismatch is
        // exactly why its own primary copy needed name-only matching in the
        // first place), so without this it always reads as plain
        // unrecognized junk instead of "Not needed here (required by X)".
        // `confirmedRedundant` here means "this game's archive is already
        // claimed by something real" — there's no hash key to check against
        // `satisfiedHashesByGameName` (the whole point is this file's own
        // hash isn't a recognized one), so claimed-archive presence is the
        // closest available signal.
        if let game = romsByName[file.file.name.lowercased()] {
            let confirmedRedundant = claimedArchiveURLsByGame[game.name.lowercased()]?.isEmpty == false
                && Self.sizeMatchesDeclaredRom(file.file, game: game)
            return (game, confirmedRedundant)
        }
        // jensyleo's own report (2026-09-30): a SECOND, physically
        // identical copy of a single-rom archive `match(...)`'s own
        // single-rom name-trust fallback (see that fallback's own doc
        // comment) claimed — e.g. a duplicate "BattleCity (Japan) (En).zip"
        // sitting in a different ROM folder, its own entry name never
        // matching any DAT rom name either — had NOTHING in `romsByHash`
        // (its content isn't a recognized hash) OR the plain `romsByName`
        // check just above (`file.file.name` is the ENTRY's own name,
        // which that fallback deliberately never requires to match
        // anything) to find at all, so it fell all the way through to
        // plain gray "Unrecognized" instead of "Duplicated archive, not
        // needed here" — the exact confusion behind jensyleo's own
        // explicit rule: "Asi sea duplicado, los fix de nombre y
        // cualquier otro deben aplicar sin problema" (a duplicate must
        // still be recognized and actionable, never silently invisible).
        // `romsByName.isEmpty == false` is this function's own existing
        // signal for "nameOnlyMatching is on" (see its own call-site doc
        // comment) — reused here rather than threading a redundant new
        // parameter through just for this one extra check.
        if !romsByName.isEmpty, isArchiveEntry,
           let game = gamesByName[file.file.url.deletingPathExtension().lastPathComponent.lowercased()],
           game.roms.count == 1,
           // A SECOND copy of the archive only: another entry (a readme, a
           // sidecar) inside the very archive that game already claimed is
           // junk in the real copy, not a duplicate of it.
           claimedArchiveURLsByGame[game.name.lowercased()]?.contains(file.file.url) != true {
            let confirmedRedundant = claimedArchiveURLsByGame[game.name.lowercased()]?.isEmpty == false
                && Self.sizeMatchesDeclaredRom(file.file, game: game)
            return (game, confirmedRedundant)
        }
        return nil
    }

    /// Name-only redundancy is only "confirmed" when the file's size equals a
    /// size the DAT declares for that game (±copier header). A different file
    /// that merely shares the name (a hack, a translation) must never be
    /// deletable as a spare copy. Size-incomparable containers never qualify.
    private static func sizeMatchesDeclaredRom(_ file: ScannedFile, game: DATGame) -> Bool {
        guard isSizeComparable(file) else { return false }
        return game.roms.contains { rom in
            rom.size > 0 && [0, 16, 64, 128, 512].contains(file.size - rom.size)
        }
    }

    /// Deduplicated AND sorted ascending — the sort is what makes "the first
    /// ROM folder that has a copy owns it" a guaranteed rule rather than an
    /// accident.
    ///
    /// jensyleo's own requirement (2026-08-06), after testing the same
    /// archive present in several ROM folders: the first folder holding a
    /// copy must always be treated as the original (green/`.correct`) and
    /// every other copy as a duplicate (yellow) — never ambiguous, never
    /// dependent on which folder happened to be scanned last.
    ///
    /// A file's index here is its position in `hashedFiles`, which follows
    /// `FolderScanner.scan(paths:)`'s own walk over the system's ROM folders
    /// in configured order (`CollectionHasher` preserves input order — see
    /// its own tests). So the lowest index IS the earliest folder, and a rom
    /// claiming its first available candidate claims the earliest folder's
    /// copy. That only held incidentally before: every caller below
    /// *concatenates* two separate index lists (a plain-hash lookup plus a
    /// header-stripped one), and concatenation is not ordered — a later
    /// folder's copy matching by plain hash sorted ahead of an earlier
    /// folder's copy matching only after header-stripping, handing the claim
    /// to the wrong folder. Sorting here removes that whole class of
    /// order-dependence in one place.
    private static func uniqued(_ indices: [Int]) -> [Int] {
        var seen = Set<Int>()
        return indices.filter { seen.insert($0).inserted }.sorted()
    }

    private static func index<Key: Hashable>(_ hashedFiles: [HashedFile], by keyPath: KeyPath<HashedFile, Key>) -> [Key: [Int]] {
        var result: [Key: [Int]] = [:]
        for (offset, file) in hashedFiles.enumerated() {
            result[file[keyPath: keyPath], default: []].append(offset)
        }
        return result
    }

    /// Same as `index`, but for a hash field `HashAlgorithms` may not have
    /// computed for a given file (`nil`) — those files simply aren't
    /// indexable by this particular hash, rather than all colliding into
    /// one giant "nil" bucket that a real declared hash could never
    /// actually look up anyway.
    private static func indexOptional<Key: Hashable>(_ hashedFiles: [HashedFile], by keyPath: KeyPath<HashedFile, Key?>) -> [Key: [Int]] {
        var result: [Key: [Int]] = [:]
        for (offset, file) in hashedFiles.enumerated() {
            guard let key = file[keyPath: keyPath] else { continue }
            result[key, default: []].append(offset)
        }
        return result
    }

    /// Groups zip-entry `HashedFile`s by their containing archive's name
    /// (without extension, lowercased) — a loose file (`url` *is* the file
    /// itself, not a container) has no archive identity and is excluded, so
    /// it never wrongly satisfies another game's archive-scoped lookup.
    private static func nameWithoutExtension(_ name: String) -> String {
        (name as NSString).deletingPathExtension
    }

    private static func indexByArchiveName(_ hashedFiles: [HashedFile]) -> [String: [Int]] {
        var result: [String: [Int]] = [:]
        for (offset, file) in hashedFiles.enumerated() {
            // A loose file is indexed by its own base name too: for a
            // single-ROM game it IS the game's "archive" (see `candidates(for:)`),
            // so a game stored as a bare `.z64`/`.nes` is not second-class to
            // a zipped one.
            let archiveName = file.file.url.deletingPathExtension().lastPathComponent.lowercased()
            result[archiveName, default: []].append(offset)
        }
        return result
    }

    /// `archiveNameIndex` groups by archive NAME alone (already
    /// extension-agnostic — `.deletingPathExtension()` above means a
    /// `naomi.zip` and a `naomi.7z` share one bucket) — but a name can be
    /// shared by two PHYSICALLY DISTINCT archives (two different real
    /// files, in two different ROM folders) that are not the same archive
    /// at all, just two files that happen to be called the same thing.
    /// Real case found live by jensyleo (2026-09-17): `SEGA/naomi.zip`
    /// (the genuine, 37-rom Naomi BIOS) and a stray, unrelated
    /// `CPS2/naomi.zip` containing exactly one rom the DAT also recognizes
    /// as belonging to "naomi" — pooling both archives' entries into one
    /// candidate set for resolving "naomi"'s own roms let the stray CPS2
    /// file silently patch in as extra content for the SEGA archive's own
    /// audit, so BOTH files displayed green/"Correct" even though the
    /// CPS2 one is, on its own, missing all but one of "naomi"'s roms.
    /// jensyleo's own rule (2026-09-17): a duplicate requires the SAME
    /// name AND byte-identical content — anything sharing just the name
    /// must be judged on its own, so an incomplete stray copy reads as
    /// incomplete, not silently absorbed into a different archive's
    /// "Correct" verdict. This keeps every OTHER index sharing the name
    /// out of `ownArchiveIndices`/`familyArchiveIndices`; whatever's left
    /// unconsumed here still gets a real verdict through the ordinary
    /// surplus/`requiredByGameDescription` path afterward (already
    /// byte-identical content there still reads as a true duplicate, same
    /// as before this change).
    ///
    /// Picks the single owning URL the same way `uniqued(_:)` already
    /// establishes as this file's own "first folder always owns it"
    /// convention (lowest index = earliest folder in scan order) — with
    /// the same `isRecentlyScanned` override already used for the
    /// exact-duplicate tie-break elsewhere in this file: a folder just
    /// re-scanned loses the claim, so re-scanning one same-named archive
    /// alone can't strand the OTHER one's already-correct audit.
    /// CRITICAL SAFETY FIX (2026-09-17, jensyleo's own real, live incident):
    /// recency alone used to decide the "primary" URL above, exactly like
    /// the genuine-duplicate tie-break elsewhere in this file. That's safe
    /// ONLY when every candidate is an equally-valid, interchangeable copy
    /// (true duplicates — recency is a fair coin flip between them). It is
    /// NOT safe here: `naomi.zip` in `SEGA` (the real, complete 37-rom
    /// Naomi BIOS) and `naomi.zip` in `CAPCOM/CPS2` (a stray file holding
    /// just ONE unrelated rom) share a name but are wildly unequal in
    /// actual completeness. Because SEGA had merely been rescanned more
    /// recently, recency alone picked CPS2 as "primary" — stripping ALL 37
    /// of SEGA's own roms out of `ownArchiveIndices` for "naomi", turning
    /// every one of them into a `SurplusFile` (100% of SEGA's own archive
    /// now "redundant"), which the SAME day's "Remove Redundant File(s)…"
    /// then correctly-per-its-own-logic, catastrophically deleted —
    /// permanently destroying the user's real, complete BIOS archive while
    /// leaving the genuinely-incomplete stray file untouched. Recency must
    /// never outrank actual completeness. `completeness(_:)` below counts
    /// how many of THIS game's own declared roms a candidate URL can
    /// satisfy; the URL winning on completeness is primary regardless of
    /// scan history, and recency only arbitrates a true tie (both
    /// candidates equally complete — the genuine-duplicate case this
    /// mechanism originally shipped for, still handled the same way).
    private static func primaryArchiveIndices(_ indices: [Int], hashedFiles: [HashedFile], isRecentlyScanned: [Bool], game: DATGame) -> [Int] {
        guard !indices.isEmpty else { return [] }
        var indicesByURL: [URL: [Int]] = [:]
        for index in indices {
            indicesByURL[hashedFiles[index].file.url, default: []].append(index)
        }
        guard indicesByURL.count > 1 else { return indices }

        func completeness(_ urlIndices: [Int]) -> Int {
            var satisfiedRomNames = Set<String>()
            for rom in game.roms {
                guard !satisfiedRomNames.contains(rom.name) else { continue }
                if urlIndices.contains(where: { matches(hashedFiles[$0], rom) }) {
                    satisfiedRomNames.insert(rom.name)
                }
            }
            return satisfiedRomNames.count
        }

        let candidates = indicesByURL.map { url, urlIndices -> (url: URL, indices: [Int], completeness: Int, minIndex: Int) in
            (url, urlIndices, completeness(urlIndices), urlIndices.min() ?? Int.max)
        }
        let bestCompleteness = candidates.map(\.completeness).max() ?? 0
        let mostComplete = candidates.filter { $0.completeness == bestCompleteness }
        let winner: (url: URL, indices: [Int], completeness: Int, minIndex: Int)
        if mostComplete.count == 1 {
            winner = mostComplete[0]
        } else {
            // A genuine tie in completeness (the true-duplicate case, or
            // several equally-incomplete strays) — recency, then earliest
            // folder order, exactly as before this fix. A real bug caught
            // here before it ever shipped: `mostComplete.first { ... }`
            // over a `[URL: [Int]]`-derived array has NO guaranteed order
            // (dictionary iteration order is unspecified in Swift) — when
            // every candidate is equally "not recently scanned" (the
            // common case, `recentlyScannedPaths` empty), `.first` would
            // pick whichever happened to land first in that unordered
            // array, not necessarily the earliest folder. `min(by:)` over
            // an explicit (recency, index) comparison is deterministic
            // regardless of dictionary ordering.
            winner = mostComplete.min { a, b in
                let aRecent = isRecentlyScanned[a.minIndex]
                let bRecent = isRecentlyScanned[b.minIndex]
                if aRecent != bRecent { return bRecent }
                return a.minIndex < b.minIndex
            }!
        }
        return indices.filter { hashedFiles[$0].file.url == winner.url }
    }

    private static func indexStripped<Key: Hashable>(_ hashedFiles: [HashedFile], by keyPath: KeyPath<HeaderStrippedHash, Key>) -> [Key: [Int]] {
        var result: [Key: [Int]] = [:]
        for (offset, file) in hashedFiles.enumerated() {
            guard let stripped = file.headerStripped else { continue }
            result[stripped[keyPath: keyPath], default: []].append(offset)
        }
        return result
    }

    /// `indexOptional`'s counterpart for a header-stripped hash field.
    private static func indexStrippedOptional<Key: Hashable>(_ hashedFiles: [HashedFile], by keyPath: KeyPath<HeaderStrippedHash, Key?>) -> [Key: [Int]] {
        var result: [Key: [Int]] = [:]
        for (offset, file) in hashedFiles.enumerated() {
            guard let stripped = file.headerStripped, let key = stripped[keyPath: keyPath] else { continue }
            result[key, default: []].append(offset)
        }
        return result
    }

    /// A rom matches a file either by its raw (whole-file) identity, or —
    /// if the file has a detected copier header — by its header-stripped
    /// identity, so a headered console dump matches the headerless
    /// identity a No-Intro/Goodxxx-style DAT actually declares. Returns
    /// which of the two paths matched (`nil` for no match) rather than a
    /// plain `Bool` — jensyleo's own request (2026-07-30): a match that
    /// only succeeded once the header was stripped is a real, surfaceable
    /// distinction from a byte-identical file (see `RomMatchStatus`'s own
    /// `viaHeaderStrip` flag and `AuditEntry.matchedViaHeaderStrip`), not
    /// something to report identically as plain "Ok". **Not yet verified
    /// live against a real console dump** — none of NES/Lynx/SNES/Game
    /// Boy/PC Engine/Master System/Genesis were available to test this
    /// session; re-check the actual UI text next time one of those systems
    /// gets a real headered ROM scanned.
    private static func matchKind(_ hashedFile: HashedFile, _ rom: DATRom) -> MatchKind? {
        if matchesRaw(hashedFile, rom) { return .raw }
        if let stripped = hashedFile.headerStripped, matchesStripped(stripped, rom) { return .stripped }
        return nil
    }

    private static func matches(_ hashedFile: HashedFile, _ rom: DATRom) -> Bool {
        matchKind(hashedFile, rom) != nil
    }

    private enum MatchKind {
        case raw
        case stripped
    }

    // A hash field is only ever compared when *both* the DAT declares it
    // and the scan actually computed it (`HashAlgorithms` may have skipped
    // an algorithm for speed) — a rom whose declared CRC the user disabled
    // computing isn't thereby rejected, it's just not confirmed *by that
    // particular hash*; it can still match on whichever hash(es) were
    // computed, or on size alone if none were declared at all.
    private static func matchesRaw(_ hashedFile: HashedFile, _ rom: DATRom) -> Bool {
        guard hashedFile.file.size == rom.size else { return false }
        if let crc = rom.crc, let fileCRC = hashedFile.hash.crc32, crc != fileCRC { return false }
        if let md5 = rom.md5, let fileMD5 = hashedFile.hash.md5, md5 != fileMD5 { return false }
        if let sha1 = rom.sha1, let fileSHA1 = hashedFile.hash.sha1, sha1 != fileSHA1 { return false }
        return true
    }

    private static func matchesStripped(_ stripped: HeaderStrippedHash, _ rom: DATRom) -> Bool {
        guard stripped.size == rom.size else { return false }
        if let crc = rom.crc, let fileCRC = stripped.hash.crc32, crc != fileCRC { return false }
        if let md5 = rom.md5, let fileMD5 = stripped.hash.md5, md5 != fileMD5 { return false }
        if let sha1 = rom.sha1, let fileSHA1 = stripped.hash.sha1, sha1 != fileSHA1 { return false }
        return true
    }
}
