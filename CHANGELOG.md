# Changelog

All notable changes to ROMForge are documented in this file.

## [Unreleased]

## [1.10.3] - 2026-12-29

### Added
- **Assign to Game…** (Games table context menu, consoles): for an unrecognized file, pick the DAT game it is and the file is renamed to that game's name. Use "Fix Misnamed ROMs Inside…" afterwards for the entry inside an archive.
- "Remove Useless Files" can now remove an unrecognized entry (`readme.html`, `.url`, `.txt`) from inside a `.7z`, using 7-Zip.

### Fixed
- Name-only matching ("Ignore CRC/hash verification"): a single-ROM game whose exact content sits in an archive named like no game of the DAT now claims it as misnamed, so "Fix Mismatched Files" and "Fix Misnamed ROMs Inside…" can act on it, also when several archives are selected. An archive named like another game is never taken.
- Games table (consoles): the "File name" and "Expected file name" columns no longer flip between the `.cue` and the `.bin`; they show the name without extension. The right-hand Roms panel keeps full names.
- "Reveal in Finder" on a path that no longer exists (a NAS that is off or unmounted) showed an unrelated folder; it now shows an alert.
- Wii U no longer offers RetroArch as its emulator (it pointed at a core that does not exist); a custom emulator is used instead.
- Documentation: removed a reference to a local-only file and a personal path.

## [1.10.2] - 2026-12-15

### Fixed
- A disc game stored loose in its own folder (`.cue` plus track files) showed as unmatched, with its files flagged as surplus, whenever the collection also held compressed games. A folder named exactly like the game now counts as that game's container.

### Changed
- Settings → Systems: the sidebar is split into **Arcade** (MAME) and **Consoles**. Consoles lists "All consoles" (settings shared by every console) and one row per manufacturer; each manufacturer page shows only its own systems, so the page is no longer one very long list.

## [1.10.1] - 2026-12-14

### Fixed
- Name-only matching ("Ignore CRC/hash verification"): a compressed disc image (`.wbfs`, `.rvz`, `.ciso`, `.gcz`, `.nkit`) named like the game now counts as the DAT's `.iso`, so a Wii or GameCube collection of such files is no longer reported as unknown.
- Name-only matching for discs made of several files: an archive named like the game is trusted, and its `.cue` and track files are paired by extension and track number instead of requiring the DAT's exact entry names. Entries with another name read as misnamed and can be fixed.
- "Scan this file" (and any scoped rescan) made the other games of the system disappear when name-only matching is on: files that are never hashed were left out of the scan cache. They are kept now.
- A disc archive with the right tracks under a wrong archive name is offered "Fix Mismatched File" even when its `.cue` differs from the DAT's; `.cue` and `.gdi` sheets no longer count against the match, and a track shared by two releases (the same audio on the USA and Europe discs) no longer hides which release the archive completes.
- Renaming the track files of a disc inside a `.7z` or `.zip` now renames the `.cue` as well and rewrites its `FILE` lines, so the disc still opens in an emulator.

### Added
- `test-dats/`: the Redump Sega Saturn and Sony PlayStation DATs.
- A regression safety net for systems that already work: per-system scenarios (`SystemRegressionTests`), `Scripts/check-systems.sh` and a pre-commit hook that runs it when the core changes. Documented in `DEVELOPER-NOTES.txt`, Part 6.

## [1.10.0] - 2026-12-14

### Changed
- Documentation: the identification-states reference, filter checkpoint, NAOMI BIOS case study, manual testing checklist and roadmap are merged into a single `DEVELOPER-NOTES.txt`; the repository keeps only `README.md`, `CHANGELOG.md` and `SECURITY.md` as Markdown. References in the README and in code comments point to it.

### Fixed
- Settings: the tabs (General, View Options, Fix, Systems) only reacted to a click on their icon or caption; a click on the empty space around them did nothing, which made "Systems" hard to hit. The whole tab is now clickable.

### Added
- Console systems recognize CD and GD-ROM `.chd` images against Redump DATs. A CHD's own hash covers the whole disc and never matched the per-track entries Redump lists, so the scan now rebuilds the `.cue` and every `Track N.bin` of the disc inside the CHD (without writing anything) and hashes them. Verified against Redump's Dreamcast DAT with three GD-ROM CHDs (all 12 files match); other CD systems use the same path but have not been checked against real files yet. Results are cached, so only a new or changed CHD is read again. The FLAC audio codec (`cdfl`) is decoded in Swift; LZMA-compressed hunks still need Homebrew's `xz`.
- `test-dats/`: sample No-Intro and Redump DAT files (metadata only, stored unmodified) for trying the app, with a README that states their sources, ownership and terms, and a manifest with each file's SHA-256.

## [1.9.3] - 2026-11-23

### Added
- Systems can be renamed from the sidebar's context menu ("Rename…"); the system's Maintenance subfolder follows the new name.
- Nintendo Switch: every scan rebuilds a generated TitleDB DAT from the files on disk, so updates and DLC added later are recognized without regenerating it by hand. The Log says when it was rebuilt.
- Nintendo Switch: "Generate from TitleDB…" still refreshes the title database when the ROM folders are not reachable (NAS disconnected) and says the DAT will be rebuilt on the next scan.

### Fixed
- A second copy of an archive under another name (for example `VAmazing….zip` next to `Amazing….zip`) is listed as its own row. Before, both were folded into one row that painted the real game amber and hid the duplicate.
- Delete, Move to Trash, Copy and Move in File Actions now act on every file of a game made of several loose files (a Switch base, update and DLC; a disc's `.cue` and tracks) instead of one file per click.
- "Fix Mismatched File" is no longer offered when the file already has the right name, and a rename to an identical name is never planned.
- Adding a system with "scan after adding" enabled now scans it right away.
- A save, patch, playlist or artwork file named after a game (`Game.srm`) is never taken for the game's ROM under name-only matching.
- Right-clicking a game could freeze the app for about a second on large systems; the planning behind the menu's counts is now cached until the next scan.
- Switching systems was slow after each launch because every ZIP comment was read again over the network; they are kept on disk between launches.
- RetroArch is opened as a normal app instead of a child process, which made macOS list ROMForge under Login Items & Extensions → Allow in the Background. A failed RetroArch launch is now reported by RetroArch itself.

## [1.9.2] - 2026-11-11

### Fixed
- Nintendo Switch: "Generate from TitleDB…" downloaded the ~90 MB title database on every click and parsed it in a way that used several gigabytes of memory, slowing the network and the whole Mac. A copy younger than a day is reused now, and only each title's ID and name are decoded (about 180 MB, under a second).
- Help: links now show the pointing-hand cursor and open on click.

## [1.9.1] - 2026-11-11

### Fixed
- Nintendo Switch: the scan's "Done" line in the Log turned amber when the only missing entries were newer published updates (listed by the TitleDB DAT as available); it is green now, and still amber when anything else is missing.
- Log colors: "Nothing to …" messages that mean the collection is already clean (every name already matches, no redundant or unrecognized files, no comments, no BIOS or chips to organize…) are green instead of orange; neutral ones (no donor, no samples found, nothing to merge) use the normal color. Orange is kept for real problems and actions the user must take.

## [1.9.0] - 2026-11-10

### Added
- Nintendo Switch: "Generate from TitleDB…" in Settings → Systems → Consoles builds a DAT for a Switch system from its own ROM folders and the public title database (official names and latest versions). There is no hash DAT for whole `.nsp` files, so this one matches by name; it groups each game's base, update and DLC under one game and lists the newest published update as missing when the collection does not have it.
- Nintendo Switch: the Roms panel's Info column says whether each file is the Base, an Update (with its update number) or DLC (with the add-on's name), read from the Title ID in its name, and lists them in that order.
- Nintendo Switch: the Games table's Info column adds each game's update state ("Update 6", or "Update 11 available (have 6)") and how many DLC files it has.
- Nintendo Switch: a `.nsp` whose name carries no Title ID is identified by the one inside the file (read from its file table, never the game data).

## [1.8.1] - 2026-11-10

### Fixed
- The "Reading ZIP comments…" overlay could stay on screen indefinitely when a zip-comment read was cancelled (for example, when a newer scan replaced it); it now clears in every case.
- Game rows in the table were not linked to their DAT game when the name differed in letter case, so DAT fields (year, manufacturer, "Clone of"…) could be blank for any system. Lookups now ignore case.
- Wii U (WUX) DAT: the Game name column showed the disc ID and CRC; it now shows the game's own name.
- A DAT with a rom whose size is empty (No-Intro lists missing files that way, e.g. Wii U) was rejected as a whole; such roms are now kept as unknown size and matched by hash.
- A DAT picked as a `.zip` (as No-Intro and Redump deliver them) is unpacked on import; before, the app could not read it.

## [1.8.0] - 2026-11-05

### Added
- "Ignore CRC/Hash Verification" now offers **Names only** or **Names and file size**. With the size option, a correctly named file whose size differs from the DAT (a truncated or partial copy) is reported as Bad, without reading the file. A leading 16- or 512-byte copier header is tolerated.

- Documented the Nintendo 3DS policy: only decrypted ROMs are supported. New Help
  section ("Nintendo 3DS — decrypted ROMs only") and README section explain how
  encryption is detected, what the red "Encrypted" label and the "Not Playable"
  alert mean, and which DAT to use.

### Fixed
- "Replace Corrupted ROMs" no longer deletes the bad file before the replacement is in place: it is set aside first and removed only after the donor copy succeeds.
- Adding or rebuilding zip entries streams from disk (or a temporary file for archive-sourced entries) instead of loading multi-GB files into memory.
- With "Ignore CRC/hash verification", a same-named file is only treated as a confirmed redundant spare (deletable by "Remove Redundant") when its size also matches a size the DAT declares; a hack or translation sharing a ROM name is no longer at risk.
- Renaming a file or archive entry to the DAT's name now keeps its real container extension (`.wbfs`, `.rvz`, `.ciso`, `.n64`/`.v64`…) instead of relabeling it as `.iso`/`.z64`.
- Copy/Move to Folder with "Replace" could delete the source file (same folder, or two selected files sharing a name); the old file is now set aside and restored if the copy fails.
- Remove Useless Files no longer treats emulator saves, playlists, patches, artwork or compressed disc images (`.wbfs`, `.rvz`, …) as junk.
- Scan cache: files whose hash was skipped are no longer cached as if hashed (turning name-only mode off, or scanning one folder, left them "missing/Bad"), and cached nested zip/7z entries keep their inner path in scoped rescans.
- With name-only matching, unclaimed loose files were all treated as duplicates of each other ("confirmed redundant") because they shared the skipped-hash placeholder.
- One unreadable 7z entry no longer aborts the whole scan, and 7z entries in different subfolders with the same name no longer collapse into one.
- Saved reports: a duplicate row and the primary row (or several unrecognised entries of one archive) no longer overwrite each other on re-save, and the surplus count is correct after a relaunch.
- A scan started while another is running now waits for it to stop; cancelling a BIOS/Chips/Samples scan no longer logs "folder is empty"; 3DS header checks no longer stat files on the main thread; folder-scope checks no longer match sibling folders sharing a name prefix.
- An unreadable `systems.json` is backed up before anything can overwrite it.
- Compressed disc containers (`.wbfs`, `.rvz`, `.wia`, `.ciso`, `.gcz`, `.nkit`, `.nfs`) now get "Rename to…" suggestions and are never flagged for size: their size can never equal the full-disc size a Redump DAT declares, which silently discarded every suggestion for them.
- Window freeze during scans of large images: folder-path settings (BIOS, chips, samples, Maintenance) no longer touch the disk on every redraw, which blocked the main thread while a busy volume was being hashed.
- Scans are much faster: CRC32 now uses zlib's hardware-accelerated routine (about 100x faster than the previous byte loop), and console systems using name-only matching no longer read loose images (`.iso`, `.3ds`, `.nds`) just to compute hashes the scan ignores.
- A console game present in two forms in the same system (a `.zip` beside its `.3ds`, a `.7z` beside a `.nds`/`.iso`) now shows every copy under the game, the extra ones as duplicate rows with their own file and extension. Previously only one was visible and the other was hidden in the surplus list. MAME-style systems are unchanged.

- "Remove Useless Files…" no longer offers to delete a file that has a similar-name
  suggestion for a known game.
- Deleting unrecognized files from File Actions removes their rows without a rescan.
- Fix All no longer asks for a rescan when the last scan covered every ROM folder of the system.
- A zero-byte or unreadable zip is reported as corrupt without stopping the scan (test added).

## [1.7.0] - 2026-11-03

### Added

- Roughly 80 more platforms (Nintendo handhelds and consoles, Sega, Sony, Atari,
  NEC, SNK, computers and more), each with a hint for where its DATs come from.
- RetroArch as the emulator for every non-MAME platform, with the core picked per
  system from the ones installed, plus "Custom…" for any other emulator.
- Per-system maximum subfolder depth (MAME 1, every other system off by default).
- Nintendo 3DS: the Info column marks encrypted dumps (and decrypted ones whose
  header flag is missing) in red, Play explains why such a dump isn't playable,
  and a trimmed dump is matched to its DAT game by the product code in its header.
  Works for loose files and for `.zip`.
- Region-quality hints for 56 more platform notes; on by default for new systems,
  which also start with name-similarity renames on at 50%.
- "Not Playable" alert when a game fails to launch, with the emulator's own reason.
- Help: supported file formats, where to download DATs (clickable links), subfolder
  depth, 3DS encryption and zipped ROMs.

### Changed

- A corrupt `.zip` no longer stops a scan: it is listed as "Corrupt archive" and
  never deleted automatically.
- Scans read only the selected checksums, now also for `.7z` entries.

### Fixed

- Files with fractional-second timestamps were rehashed on every scan, because the
  scan cache compared times exactly.
- A 512-byte copier-header check forced a second full read of large images (3DS,
  Wii); it now applies only to files up to 64 MB.
- An extra file next to the ROM inside a single-ROM archive (a readme) was treated
  as a duplicate of that game, so it couldn't be removed.
- Renaming a ROM inside a `.7z`, Remove Useless Files emptying archives that held a
  single unknown ROM, and a scan hang on large SNES-MSU1 folders.
- RetroArch exiting with a non-zero status after a normal session no longer shows
  a failure alert.

## [1.6.1] - 2026-10-20

### Fixed

- A ROM folder nested inside another configured folder (for example `ROMS` and
  `ROMS/SELECTED`) listed its files twice, so single-ROM games in it read as
  "incorrect" instead of "correct". Each physical file now enters a scan once,
  for every system; real duplicates in separate folders are detected as before.

## [1.6.0] - 2026-10-20

### Added

- Nintendo 64 support: `.n64` (little-endian) and `.v64` (byte-swapped) dumps are
  converted to the DAT's big-endian order before matching, so they are recognized
  as the game they are. Mupen64Plus (`brew install mupen64plus`) and ares
  (`brew install --cask ares-emulator`) as N64 emulators.
- "Compress Each File into Its Own .zip" (File Actions and context menu): one
  zip per selected ROM, named after it; originals are kept.
- "Rename File…" in File Actions and the context menu, with a proper text field.
- Empty zips are detected and reported ("Empty zip — contains no files") instead
  of being shown as if they held a ROM; the scan log lists them and "Remove
  Useless Files…" deletes them.
- "Remove Redundant Files/ROMs…" work without a selected ROM folder (whole system).
- Fix Mismatched Files renames a single-ROM archive named after one game but
  holding another game's dump, when the right name is free.
- Name-only matching understands No-Intro revision numbers ("Rev A" = "Rev 1")
  and names that omit the language list.
- Rows with a "Possible match" rename suggestion are shown in yellow.

### Fixed

- A single-ROM game stored as a loose file (not in a `.zip`) is matched like a
  zipped one, so "Fix Mismatched Files" can rename it.
- Similarity suggestions compare the title apart from the "(Region) (Languages)"
  groups, so "Mario Kart 64.zip" now matches "Mario Kart 64 (Europe) (En,De)" at a
  50% threshold; candidates are filtered by size first and ties prefer the
  plainest name.
- macOS sidecars (`._x`, `__MACOSX/…`) are never taken for a game's content, so
  "Remove Useless Files…" can delete them from inside a correct zip.
- Rename failures are shown in an alert with the reason.

## [1.5.0] - 2026-10-16

### Added

- Game Boy Advance support: "GBA" platform, mGBA as its emulator
  (`brew install --cask mgba-app`), and better handling of GBA DAT name tags
  (multi-game language lists like "En,Fr,De+En", Test Program, Debug, Netcard,
  Unknown region).
- SNES cartridge info: the map mode (LoROM/HiROM) and expansion chip
  (Super FX, SA-1, Cx4, DSP, S-DD1…) read from each ROM's own header at the
  end of a scan — also inside zips — cached, and shown without touching the
  disk or network while browsing.
- "SNES-MSU1" platform for MSU-1 hacks: a game's ROM, `.msu`, `.bml` and `.pcm`
  tracks are grouped into one row per game folder (instead of hundreds of
  "unknown" files), labeled "MSU-1 hack · N audio tracks", named after the base
  game, and never offered to "Remove Useless Files".
- "Remove Useless Files" never deletes another program's files (Batocera/
  EmulationStation `gamelist.xml`, `images`, `videos`, `manuals`…).
- Your own region-quality notes file; more built-in notes (Zelda: A Link to the
  Past as "Japan or USA").
- Help topics: "SNES-specific notes", "SNES MSU-1 hacks".

### Fixed

- A zip holding the real ROM plus its macOS `._` sidecar could be matched on
  the 305-byte sidecar (with "Ignore CRC/hash verification" on) — sidecars never
  claim a game now, name matches that also verify by content win, and a
  sidecar never gets a rename suggestion.
- Zipped ROMs handed to emulators that cannot open zips are extracted to a
  temporary file, refusing archives that expand past 1 GB and pruning old
  extractions.
- The sidebar section header "CONSOLES" is no longer cut to "CONSOL…".

## [1.4.2] - 2026-10-05

### Added

- Your own region-quality notes: a plain JSON file
  (`~/Library/Application Support/ROMForge/RegionQualityNotes.json`) that
  works for every console system. A note can add a new entry, override a
  built-in one, name several equally good regions (`tiedRegions`), apply to
  one platform or all of them, or switch a built-in note off
  (`"disabled": true`). Settings → Systems → Consoles → Region-quality hints
  gains "Open Notes File", "Reload" and "Export Built-in Notes", plus a live
  count of loaded notes and a list of any problem found in the file. The file
  is only ever displayed (never executed), links are limited to http/https,
  and a mistake in one note never hides the others.
- Help: a full "Region-quality notes (and your own)" topic — file format,
  every field, how games are matched, worked examples, limits and a
  troubleshooting checklist.
- Help: a "SNES MSU-1 hacks" topic with how an MSU-1 game is built and
  recommended sources for patches and audio packs.

### Changed

- Region-quality note matching ignores upper/lower case.

## [1.4.1] - 2026-10-04

### Added

- Per-system emulator and per-system DAT for console systems (Settings →
  Systems → Consoles), with the emulator list limited to what can run each
  platform (NES: Nestopia/FCEUX, SNES: Snes9x, any: Custom).
- Platform picker lists every planned platform (Nintendo, SEGA, Sony,
  Microsoft), each with a media kind (cartridge, disc, catalog-only) and a
  DAT hint; catalog-only platforms never offer Play.
- "Game group" replaces "Clone of" on console systems (column and detail
  row), showing the tag-stripped title of the group's best representative
  (USA retail, else World, else Europe, else the DAT parent). Console
  filters "Clones"/"Originals" are labeled "Other versions"/"One per game".
- A skipped-RAR notice in the scan log.

### Fixed

- "Scan All Folders" appeared to do nothing on a folder holding multi-GB
  `.rar` volumes: every RAR was hashed whole over the network. RAR volumes
  (`.rar`, `.r00`–`.r99`) are no longer hashed.
- The emulator opened empty when the game was sent to an app that was not
  running yet — the emulator is now launched first and the game opened once
  it has finished launching. Zipped ROMs are extracted to a temporary file
  for emulators that cannot open zips (Snes9x).
- Launching a ROM that is not reachable (e.g. an unmounted network volume)
  now reports it in the log instead of opening an empty emulator.
- Removed the console-wide "re-point every console at one DAT" button, which
  was wrong as soon as two consoles existed.

## [1.4.0] - 2026-10-02

### Added

- SNES support: Snes9x as a supported console emulator.
- Game detail panel for console systems (NES, SNES, …): a "From the DAT"
  section with region, video standard, languages, release stage, revision,
  distribution, flags, declared ROM files (size, CRC, MD5, SHA-1, SHA-256,
  serial, header; the iNES header is decoded for NES) and other versions of
  the same game — shown even before a system is scanned.
- Game detail panel for MAME: machine type, ROM/CHD inventory, CPUs, sound
  chips, driver status, display, players/coins and the clone family.
- Region-quality notes for 5 more NES and 8 SNES games, each with a verified
  source. A note can now list several equally-good regions ("Japan or USA")
  when no single region clearly wins, and is scoped to its own platform so
  it never fires for another platform's game of the same title.

### Changed

- The sidebar now has only two sections: "Arcade" and "CONSOLES".

## [1.3.1] - 2026-10-01

### Fixed

- Region-quality hints were written in Spanish in the (English) app UI —
  translated to English.
- Two of the three region-quality source links pointed at a bare homepage
  instead of the actual cited comparison report — corrected to the real,
  verified URLs.
- Region-quality matching never worked for a game whose Japanese release
  uses a genuinely different DAT title (e.g. Bionic Commando → "Hitler no
  Fukkatsu - Top Secret", Rush'n Attack → "Green Beret") — added support
  for alternate per-game titles.
- A hovered region-quality source link's pointing-hand cursor could get
  stuck app-wide if the row disappeared mid-hover (e.g. selecting a
  different game while hovering) — switched from a cursor push/pop stack
  to a plain set/restore.

## [1.3.0] - 2026-10-01

### Added

- Region-quality hints: a per-system opt-in (Settings → Systems → Consoles)
  that flags a game with a hand-curated note that another region's release
  is meaningfully better/more complete (seeded with Contra, Rush'n Attack,
  and Bionic Commando) — shown as a badge in the Games/Roms panels, a full
  note row (with a clickable source link and a copy button) in the detail
  panel, and a hover tooltip.
- NES/console Help topic covering: choosing a Headered vs. Headerless DAT,
  the mapper/audio-expansion-chip naming in the Info panel, why a duplicate
  archive never blocks Fix, and scanning over a NAS.
- Scanning a network-mounted (SMB/AFP/NFS) ROM folder with "Number of
  threads" left on "Auto" now automatically uses a higher worker count,
  since each worker mostly waits on the network rather than competing for
  CPU — a manual override still always takes priority.
- Add System's "Category" picker replaced with a fixed "Platform" list
  (NES/SNES/N64/MAME/SEGA Genesis/Otros); "Name" is now a free label.
- The scan progress bar now covers every real phase (DAT loading, the
  folder walk, every post-match annotation pass, and the zip-comment
  preload tail) as one unified, monotonically increasing fraction, instead
  of several phases running with the bar frozen or already hidden.

### Fixed

- **Real hang**: opening a Games-table context menu could freeze the whole
  app — two preview-count functions did a live, synchronous NAS archive
  read on every menu open; both are now cache-backed, with the expensive
  one pre-warmed during the scan itself.
- A zip-comment preload task's own progress flag could get stuck `true`
  forever if cancelled mid-flight by a fast folder click, leaving the scan
  overlay stuck on screen indefinitely.
- A legacy system (saved before the category picker existed) could be
  grouped into a separate "SYSTEM" sidebar section instead of alongside
  same-platform systems added since.

## [1.2.0] - 2026-09-30

### Added

- NES mapper audio-expansion chip naming: the Info panel's "Mapper" line now names the real
  chip when the mapper implies one (Konami VRC6/VRC7, Nintendo MMC5, Namco 163), instead of just
  the raw mapper number.
- A duplicate archive's name/rom-entry mismatches can now always be fixed, never blocked just
  because the archive is a duplicate — applies to both single-rom name-trust matches and general
  hash-based matches (MAME included).
- Renamed the "Trust file names for console/computer systems" setting to "Ignore CRC/hash
  verification for console/computer systems" — more literal about its actual effect.

### Fixed

- **Security**: `RebuildExecutor`'s two zip-extraction code paths (used during Rebuild/Repair file
  writes) had no zip-bomb guard, unlike the hashing path (`ZipArchiveHasher`/
  `SevenZipArchiveHasher`) — a crafted archive could decompress unbounded data during an actual
  file write. Now aborts past 10x the entry's declared size, same as the hashing path.
- "Remove Zip Comments" (toolbar, context menu, and "Fix All" alike) could report success in the
  log while the table and Info panel kept showing "Has ZIP comment" — root cause: the comment
  lives entirely outside `AuditEntry`/`AuditReport`'s own `Equatable` data, so the one place that
  ever invalidated the display cache (`onChange(of: auditReport)`) never actually fired for a
  comment-only change. Fixed by invalidating the cache directly at each of the three call sites
  instead of relying on that side effect.
- A self-referential "Possible match" suggestion (an already-correctly-named archive suggesting
  a 100% match against its own name) no longer appears — it was never actionable and just
  contradicted Fix's own "Nothing to fix" result for the same file.

## [1.1.0] - 2026-09-30

### Added — DAT metadata enrichment

Logiqx/No-Intro DAT parsing now also reads `category`, `serial`, `sha256`, and a rom's `header`
(iNES header bytes, when declared) — surfaced in the detail panel for any DAT that provides them.
A stale cached DAT parsed before these fields existed no longer silently keeps serving `nil` for
them (`DATFileCache`'s format version was bumped to force a fresh reparse).

### Added — name-similarity assisted matching for console/computer systems

Two new, always opt-in aids for a console/computer system with "Trust file names" enabled
(Settings → General → Matching — never available for an Arcade/MAME system):

- **GoodTools-to-No-Intro region-tag translation** — a deterministic table (`(U)` → `(USA)`,
  `(JU)` → `(Japan, USA)`, trailing-article reorder, apostrophe-insensitive comparison) folded
  directly into matching, so a GoodTools-named collection matches a No-Intro DAT without renaming
  anything first.
- **Fuzzy "possible match" suggestions** — per-system toggle and confidence slider (50–90%),
  surfaced as "Possible match: *name* (*confidence*%)" in the Info column for a file the DAT can't
  recognize by content at all. Purely informational at low confidence: "Fix Mismatched Files"/"Fix
  Misnamed ROMs Inside Their Archives…" only ever turns a suggestion into a real rename once it
  *also* clears a fixed, independent 90%-confidence floor and the candidate's own declared file
  size — regardless of how low the display threshold is configured. Several real conflicts (two
  unclaimed files independently qualifying for the same rename target; a DAT-declared name
  differing from an existing file only by case, which macOS's own case-insensitive filesystem
  would collide on for real) are resolved deterministically rather than left to whichever
  operation happened to run first.

### Fixed — "Scan All Folders" reused a stale, pre-enrichment DAT cache

See "DAT metadata enrichment" above — the same cache-versioning fix also resolved this.

## [1.0.1] - 2026-09-28

### Changed — "Required BIOS" column and detail row

Now shows "\<BIOS description\> / \<file name\>.zip" (e.g. "Neo Geo BIOS / neogeo.zip") instead of the
BIOS machine's bare internal name (e.g. "neogeo"), in both the Games table column and the detail panel
row. Display-only — the underlying data `OrphanedBIOSDetector` depends on to find BIOS machines no
longer in use is untouched.

### Fixed — two real compiler warnings from Swift's strict concurrency checker

`ROMForgeUninstaller.confirmAndRun()` (an `NSAlert`, always called from a SwiftUI menu button already on
the main thread) is now explicitly `@MainActor`. A background-task's own cache write-back inside
`scan()` no longer uses an inconsistent `[weak self]` capture when the enclosing scope already holds
`self` strongly. No behavior change in either case — both were compiler warnings, not runtime bugs.

## [1.0.0] - 2026-09-26

First stable release. Every 0.x release up to and including 0.3.1 (see below) shipped the full pipeline
this milestone represents: DAT parsing (Logiqx/ClrMamePro XML and MAME `-listxml`), multi-folder scanning
and hashing, full audit reporting, real write actions (rename, rebuild, repair from Maintenance/sibling
sets/donor folders, remove useless/redundant content, samples, BIOS/Complementary Chips organization),
a persisted SQLite-backed report, and a native multi-system SwiftUI interface for both MAME-style arcade
sets and non-MAME (Logiqx-style) consoles/computers. No functional changes from 0.3.1 — this tag marks
the app as stable and ready for general use.

## [0.3.1] - 2026-09-26

### Fixed — general slowness and freezes, especially on the first visit to a system or ROM folder

A full-session investigation of reported slowness and freezes, backed by real measurements against a
50,000+ game collection:

- Switching between systems in the sidebar tore down the entire view (and its cached DAT/report state)
  every time, even switching back to one already visited this session — `LibraryDetailView`'s own
  `.id(system.id)` recreates its `LibraryViewModel` on every switch. The DAT itself already survived
  this (a `sharedDATCache` from 2026-08-03), but the persisted audit report never did. New
  `LibraryViewModel.sharedAuditReportCache`, kept in sync at every real, authoritative report write, and
  a shared `ZipCommentCache.shared` (previously recreated empty on every switch too).
- App launch now warms every OTHER configured system's DAT and persisted report in the background, at
  low priority, so the first switch to any of them — whenever it happens — already finds a warm cache.
- "Cancelling" a superseded background recompute (switching ROM folders quickly, typing in a search
  field) only ever discarded the stale result — Swift never actually stops a `Task`'s own already-running
  CPU work just because `.cancel()` was called. Real cancellation checks added at the costliest points
  in all three recompute pipelines (ROM folder selection, Database category, post-scan refresh), so a
  superseded run now genuinely stops instead of continuing to burn CPU against the newer one.
- Reading a ROM folder's own archive comments (for the "Info" column) read every zip's comment
  sequentially, one at a time — for a NAS-backed folder with ~100 archives, at real per-file network
  latency, this alone accounted for several seconds of a single folder click. Parallelized with
  `DispatchQueue.concurrentPerform` (same technique already used for the audit database's own large
  reads), cutting a real, measured case from up to 7s down to about 1.3s.
- A separate, unconditional full-collection pass (added the same day while fixing an unrelated "Find
  ROMs…" gap) ran on every single scan regardless of whether anything was actually missing or broken —
  now skipped entirely when a scan finds nothing that could need it.
- General system memory pressure (other running applications) was found to meaningfully compound all of
  the above — not a ROMForge-specific fix, but worth knowing: closing other memory-heavy applications
  measurably improved responsiveness on its own.

### Fixed — "Find ROMs…" (formerly "Repair from Maintenance Folder…")

- Its own donor search now always covers this system's own Maintenance folder AND every one of its
  configured ROM folders, whether the action is scoped to one file/folder or not — previously, a scoped
  call (right-clicking a specific file) only ever searched Maintenance plus that exact file, never a
  sibling archive in the same folder that actually held the needed content.
- The Settings → Fix picker that used to choose between "Maintenance Folder Only" and "+ All ROM
  Folders" for the unscoped case was removed outright — it never changed anything observable once the
  above was fixed, since the broader search now always runs.
- The context-menu entry now correctly appears for a rom already shown as "Available in another game" —
  previously it only ever checked for a donor staged in the Maintenance folder specifically, never
  content already known-correct elsewhere in the very same scan.
- Renamed throughout the UI (toolbar, context menus, Settings, Help) to "Find ROMs…", better reflecting
  what it actually searches.

### Changed

- Settings → Fix → "Duplicate CHDs": the default is now "Prefer Subfolder" (was "Prefer ROM Folder
  Root").
- "Database" view: selecting a standalone game (no parent, no clones at all) now shows just its name in
  the Games panel instead of a redundant single-row table repeating the sidebar's own selection — the
  panel itself is never hidden.
- Starting a search in "Database" with no category tree expanded at all now opens "All games"
  automatically, so there's always somewhere for a match to appear.
- Context-menu icons (Games table, Roms table, and every sidebar row's own menu) now render correctly —
  a known macOS/SwiftUI platform quirk where `.contextMenu` silently drops a `Label`'s icon, forced back
  with `.labelStyle(.titleAndIcon)`.

## [0.3.0] - 2026-09-24

### Added — selecting the Maintenance folder for the first time in a session scans it automatically

jensyleo's own request (2026-09-14): clicking any other ROM folder's row just shows its already-computed
results instantly, never re-scanning — the Maintenance folder used to behave differently, requiring an
explicit "Scan Maintenance Folder" before its contents showed up at all, even the very first time it was
selected. Plain selection now triggers a real load automatically, but only once per session: the first
click reads and matches the folder's contents against the currently loaded DAT (so its own "donor
available" coloring is correct from the start), and every click after that just re-displays what's
already known, exactly like a normal ROM folder — a genuine content change still needs an explicit
"Scan Maintenance Folder" (or the toolbar's "Scan This Folder…"), since ROMForge never re-reads a folder
nobody asked it to.

### Fixed — a game with no anchor at all falsely showed every rom as "donor available"

jensyleo's own live report (2026-09-14), right after confirming "Find ROMs…" genuinely repairs a
partially-missing game: he deleted `gng.zip` entirely from CPS1 and it STILL showed yellow "donor
available" for every rom, when it should read plain red — `planRepairFromMaintenanceFolder` can never
write anywhere without an existing anchor (some rom of the game already correctly present) to attach
to, so the yellow promise was false for a genuinely absent game. `MaintenanceDonorDetector` now reuses
a new `RebuildPlanner.romsRepairableFromMaintenanceFolder` — the exact same anchor+donor-match guards
"Find ROMs…" itself uses — instead of a second, independent hash comparison, so the indicator can never
promise a fix the real action can't deliver.

### Added — scanning the Maintenance folder now forces a real scan of this system's own ROM folders first, if one hasn't run yet this session

jensyleo's own request (2026-09-14): the Maintenance folder's own "donor available" coloring is only
ever computed as part of a real scan of this system's own ROM folders — browsing Maintenance before
ever running one showed either no coloring or (worse) coloring computed against a stale/nonexistent
match report. "Scan Maintenance Folder" (toolbar and sidebar) now runs a real "Scan All Folders" first
when this system hasn't been scanned yet this session, then refreshes the Maintenance listing against
that fresh result.

### Added — a missing rom with a donor already staged in Maintenance now shows differently

jensyleo's own request (2026-09-14): after confirming live that "Find ROMs…" already correctly plans
the repair for a missing rom whose exact content sits in the Maintenance folder, the remaining gap was
purely visual — such a rom still showed the exact same plain red "Missing" as one with no known fix at
all. A new, purely informational post-pass (`MaintenanceDonorDetector`) flags a `.missing` rom whose
size + one shared hash matches something in this system's own Maintenance folder; the Roms panel's own
status icon now shows that rom with the same yellow triangle `.incorrect` already uses elsewhere,
tooltipped "a matching donor is staged... run Fix → Find ROMs". Nothing is copied or written by this —
the rom's real status stays `.missing` until "Find ROMs…" is actually run.

### Added — ROM folder context menu: "Scan This Folder", confirmation on "Remove Folder…"

jensyleo's own request (2026-09-14): each configured ROM folder's own sidebar row now offers "Scan
This Folder" directly (same action as the toolbar's "Scan" dropdown's own "Scan Folder"), and "Remove
Folder…" now asks for confirmation first (clarifying it only stops ROMForge from scanning that folder —
nothing is deleted from disk) rather than removing it immediately on click. The Maintenance folder's
own row got the same treatment — "Scan This Folder" (routed through its own read-only refresh, never a
real audit scan) and "Delete Maintenance Subfolder…" (the same per-system delete Settings → General
already offers), both reachable from the sidebar instead of a trip to Settings.

### Added — Roms panel: File Actions regardless of DAT status (Extract/Move to Trash/Delete Permanently)

jensyleo's own report (2026-09-13): the Roms panel's own right-click menu only ever offered "Fix This
Misnamed ROM…", and only when a rename was actually available — he wanted the same kind of File
Actions the Games table already has, available here too regardless of a rom's own DAT status
(Correct/Bad/Unknown/Missing), adapted for the fact a rom entry is often INSIDE a `.zip` rather than a
loose file. New right-click actions "Extract to Folder…" (a real decompression step for archived
entries — copies the rom out as a plain loose file, leaving the archive untouched), "Move to Trash…",
and "Delete Permanently…" — the latter two remove just the one entry from its own archive
(`.removeEntryFromZip`) when archived, or act on the real file directly when loose, never touching a
containing archive as a whole.

### Added — delete a system's own Maintenance subfolder (Settings → General)

jensyleo's own request (2026-09-13): "agregar la opción de eliminar Maintenance folder por sistema
(MAME, NES, etc.)". Each configured system now has its own "Delete…" button next to its name in
Settings → General → Maintenance folder, permanently removing just that system's own subfolder (and
anything a user dropped inside it) without touching any other system's — re-created empty again the
next time that system's own detail view is opened.

### Fixed — several roms sharing identical PAL content could report a false "misnamed" swap, and "Fix Misnamed ROMs…" could fail outright trying to resolve it

jensyleo's own report (2026-09-13), live-testing "Fix Misnamed ROMs Inside Their Archives…" against
real MAME sets: `chasehq.zip`/`thndzone.zip`/`thndzone4.zip` — every entry already correctly named —
logged "Could not rename a rom to 'pal20l8b-b52-17.ic18'… Refusing to overwrite existing file". Root
cause: several roms in one game can legitimately declare IDENTICAL content under different names (one
PAL chip wired to several sockets, e.g. `pal20l8b-b52-17.ic16`/`.ic18`/`.ic53`/`.ic55` all sharing one
CRC) — `ROMMatcher` claimed each such rom's first unconsumed candidate by raw index, ignoring whether
that candidate was already correctly named for it, so two already-correct entries could get cross-
assigned to each other's rom names — reported as two needless "misnamed" roms, and renaming one into
the other's name then collided with the very entry scheduled to vacate it. `ROMMatcher.match` now
prefers a candidate whose own entry name already equals the rom's declared name, when one is still
available, before falling back to the first unconsumed candidate — an already-correctly-named entry
always self-claims first.

### Added — "Remove Redundant Files…" / "Remove Redundant ROMs…" Fix actions

jensyleo's own request (2026-09-13): two new Fix actions targeting a duplicate copy of content the DAT
DOES recognize (shown as "Not needed here (required by X)"), just not needed at this exact location
because another game already claims an equivalent copy elsewhere — the exact complement of "Remove
Useless Files…" (which only ever targets content the DAT recognizes nothing about at all). Split into
two actions mirroring the existing Files/ROMs convention: "Remove Redundant Files…" deletes a LOOSE
duplicate file; "Remove Redundant ROMs…" removes just the duplicate ENTRY inside a `.zip`, never the
whole archive. Both scoped to the selected ROM folder only, same as "Remove Useless Files…".

### Added — "Replace Corrupted ROMs…" Fix action

jensyleo's own request (2026-09-13), after finding a real "Bad (hash mismatch)" rom (a genuine file
sitting in its expected slot, right name, wrong content) and asking whether a correct dump exists: a
new Fix action searches the same donor sources "Repair from Maintenance Folder…" already uses (the
Maintenance folder and/or the system's own ROM folders, per Settings → Fix → "Search missing ROMs
in"), matched purely by content hash — never by name — and, when a verified-correct copy is found,
removes the bad content and writes the correct one in its place. The donor file itself is only ever
read, never modified. Not yet enabled for jensyleo's own manual testing round (see `TESTING.es.md`).

### Fixed — Roms panel showed the wrong name for a surplus/unrecognized entry

jensyleo's own report (2026-09-13): a genuinely unrecognized entry inside an otherwise-correct archive
showed the CONTAINER's own filename (e.g. "ganryu.zip") under "File name" instead of the actual
unrecognized entry's own name, and "Rom name" showed that same real entry name as if the DAT had
declared it — misleading, since the DAT knows nothing about this file at all. `AuditReporter` now sets
`actualEntryName` for a surplus entry too (mirroring every matched-rom case), so "File name" shows the
entry's own real name; "Rom name" now shows "Unknown" for any entry with no owning DAT game.

### Added — "Remove Useless Files" reachable from the Games table's own context menu

jensyleo's own report (2026-09-13): scanning a folder with deliberately-planted unrecognized files
showed "Extra file in archive" on the affected row, but nothing in the right-click menu could act on
it — the toolbar's own "Remove Useless Files…" only ever scopes to the selected ROM FOLDER (itself
narrowed to that scope earlier the same day), never to a row picked directly in the table. Right-click
one or more Files now offers "Remove Useless File(s)…" whenever at least one of them actually has
something the DAT recognizes nothing about — same "only shown when its own preview count is > 0" rule
already governing "Fix Mismatched Files"/"Fix Misnamed ROMs Inside Their Archives…" there, and its own
always-shown confirmation dialog (this one is genuinely destructive every time, never skippable).

### Fixed — a scoped Fix's own verification rescan no longer narrows "rescan required" coverage

jensyleo's own report (2026-09-13): "rescaneo una carpeta, hago fix de un archivo, luego trato de
hacer fix en otro archivo y de nuevo me vuelve a pedir rescan, eso no es necesario, ya que ya se
escaneó la carpeta." Root cause: every scoped Fix action's own automatic post-fix verification rescan
(scoped to just the File(s) it touched, far narrower than the whole folder a prior "Scan Folder" had
already covered) was overwriting `lastScanScope` outright instead of adding to it — silently discarding
the broader coverage the folder-level scan had already established, so the very next Fix on a
different file in that same folder failed the "was this scope actually scanned recently" check for no
real reason. Scan scope now accumulates (`LibraryViewModel.mergedScanScope`): a narrower scan folds
into whatever coverage already existed rather than replacing it, and a whole-system scan — the
broadest possible — is never narrowed back down by a later scoped one.

### Fixed — "Remove Useless Files…" now scoped to the selected ROM folder only

jensyleo's own report (2026-09-13), caught live-testing this himself: it deleted unrecognized files
across every configured ROM folder at once, not just the one he had selected — surprising and
dangerous for the single most destructive action in the app. Now requires a real ROM folder selected
(the toolbar item is disabled otherwise, and disabled for the read-only Maintenance folder too, same
as "Scan Folder") and only ever plans deletions inside it, via the same `restrictToScope` mechanism
"Fix Mismatched Files" already used for its own folder scoping.

### Added — "Fix Samples" (Settings → Systems → MAME → "Samples")

jensyleo's own request (2026-09-11): "implementalo, es clave para MAME." MAME's own DAT declares a
sample's NAME only, never a hash — these are original arcade cabinet audio recordings a handful of
early-80s boards play back (Gorf, Wizard of Wor, Sinistar, Star Wars, Berzerk...), distributed
separately from any romset, so there's no dump to verify — "Fix" here can only ever mean "does the
whole samples zip this machine needs exist", never "is it the right one". `MAMEMachine`/`DATGame` now
parse the `sampleof="..."` attribute (mirrors `cloneof`/`romof`'s own one-hop sharing). A new,
off-by-default "Samples" section in Settings → Systems → MAME (MAME-exclusive by design, not Settings
→ General) lets a user enable this and choose a folder; "Fix Samples…" (toolbar → Fix) then searches a
system's own already-configured ROM folders for a same-named zip (filename only, no hashing) and copies
it in — never touches, renames, or deletes anything already in either location.

### Added — a zip's own archive comment now shows on the Games panel too

jensyleo's own follow-up (2026-09-11) after considering a dedicated "has a zip comment" column and
deciding against it ("es mejor sumarsela a la columna info"): the Roms panel's "Info" column already
surfaced a matched zip's own comment text (2026-07-30), via `ZipCommentReader`/`ZipCommentCache` — the
Games panel's own "Info" column (table column, detail-pane row, and CSV export) now reuses that exact
same mechanism, appending `" — <comment>"` when the game's own archive carries one. No new detection,
no new persisted field — purely reusing what already existed.

### Removed — "Unzip and rezip every archive" (built, then decided against)

jensyleo's own decision (2026-09-11), after asking exactly how the action worked: "elimina eso, no lo
vamos a usar, no tiene sentido para esta app." Fully removed from all three layers — `RebuildOperation
.rewriteArchiveAsTorrentZip`, its `RebuildExecutor` implementation, `RebuildPlanner.planUnzipAndRezip`,
the `LibraryViewModel`/`LibraryDetailView` wiring (toolbar action, confirmation dialog, preview count),
and its Core unit tests — rather than left disabled. Documented in DEVELOPER-NOTES.txt with the design that was
already built, for a future implementer if this decision is ever revisited.

### Removed — "Find missing roms in scavenging folders" (decided against, not deferred)

jensyleo's own decision (2026-09-11): "la idea es que solo busque las ROMs para reparación de la
carpeta de reparación o de las ya agregadas a Rom Folder" — an arbitrary scavenging folder unrelated
to any system is explicitly out of scope by design. What this toggle would have searched is already
fully covered by "Repair from Maintenance Folder…" plus its own "Search missing ROMs in" scope picker
(Maintenance subfolder alone, or that subfolder plus the system's own configured ROM folders).
Documented in DEVELOPER-NOTES.txt for a future implementer if this decision is ever revisited.

### Removed — "Allow multiple rom formats" (decided against, not deferred)

jensyleo's own decision (2026-09-11): this "Not yet available" toggle in Settings → Fix is never going
to be implemented (it would need a second write path besides the current TorrentZip-only one, with no
decision on what that would even be), so it's removed from the UI outright rather than left as
permanently-disabled clutter. Documented in DEVELOPER-NOTES.txt, with its original scope, so a future
implementer has an exact starting point if this is ever revisited.

### Added — three new Fix actions: Create Dummy ROMs, Remove Zip Comments, Unzip and Rezip

jensyleo's own request (2026-09-11): "implementa: Create dummy roms for nodump entries, Remove zip
comments y Unzip and rezip every archive." All three moved out of Settings → Fix → "Not yet
available" and are now fully implemented end to end (`RebuildOperation`/`RebuildExecutor`/
`RebuildPlanner` + `LibraryViewModel` actions + toolbar confirmation dialogs + Core unit tests):
- **Create Dummy ROMs…** creates a zero-byte placeholder for every rom the DAT itself declares
  `nodump` and that is genuinely `.missing` — never for a `nodump` rom that already has some file
  sitting in its expected slot. Capped at 64 MiB per placeholder regardless of what an absurd
  DAT-declared size asks for.
- **Remove Zip Comments…** strips the trailing comment field from every matched archive, in place —
  a pure byte-level truncation of the ZIP's own End-Of-Central-Directory record, never touching a
  single entry inside it.
- **Unzip and Rezip Every Archive…** rebuilds each game's own existing `.zip` from scratch as a fresh
  TorrentZip-conformant archive, written to a temp file and atomically swapped in so a failure never
  leaves the original truncated. Per jensyleo's own explicit decision (2026-09-11: "Se pierden al
  reempaquetar — más simple y seguro"), only roms the DAT still recognizes survive the rebuild —
  everything else (an unmatched entry, a hash-mismatched/nodump rom actually present, unrelated junk)
  is dropped rather than losslessly preserved.

All three are reachable from the toolbar's own "Fix" dropdown once added to `LibraryDetailView
.fixActionsEnabledForTesting`, per jensyleo's own one-at-a-time manual-testing policy (2026-09-09) —
built, wired, and tested, but not yet exposed by default.

### Added — a pop-up after every Fix/File Action reports success or failure (and why)

jensyleo's own request (2026-09-11): "agrega un mensaje emergente que diga si fue exitoso y con la
información de lo que hizo" plus a second one "que reporte cuando el fix falle y la razón del fallo."
Every one of the 15 write actions (the "Fix" dropdown's 10 actions, plus the 6 new File Actions) now
posts a `LibraryViewModel.FixResultAlert` right after it finishes, shown as a real alert dialog —
"Succeeded — N item(s)." or "N item(s) succeeded, M item(s) failed." with up to 8 concrete failure
reasons inline (same strings the Log panel already gets). Deliberately additive: every existing
`logSuccess`/`logWarning`/`logError` line stays exactly as it was — this reverses jensyleo's own
earlier stance (2026-08-17) that errors belong ONLY in the Log panel, not a separate modal, which is
why it's the one new thing in this entry that's genuinely a preference reversal, not a bug fix. New
Settings → General → "Notifications" → "Show pop-up after Fix/File Action completes" toggle (on by
default, per jensyleo's own follow-up: "coloca en menú general que estas ventanas emergentes sean
configurables") turns it back into Log-only reporting when off.

### Fixed — code audit (2026-09-11): compiler warnings and a defensive temp-path hardening

jensyleo's own request: a full pass for dead code, vulnerabilities, and warnings. Findings:
- **Security**: no command injection (every `Process` call already uses array-based arguments, never
  shell-interpolated strings), no zip-slip (every ZIP extraction writes to a destination `URL` ROMForge
  builds itself via `RebuildPlanner.safePathComponent`, never a raw ZIP-entry path), XXE already
  correctly hardened on every DAT `XMLParser` (`shouldResolveExternalEntities = false`, no DTD
  processing) — clean.
- **Crash risk**: no force-unwrap/`try!`/`as!` on untrusted DAT/ZIP/ROM data found.
- **Dead code**: none found — every recently-added `private` helper is actually referenced.
- **Hardening**: `LibraryViewModel.uniqueCompressedArchiveURL`'s empty-input fallback used a fixed,
  predictable path (`NSTemporaryDirectory()/Archive.zip` — a classic symlink-race pattern) instead of a
  random one; currently unreachable (its only caller already guards against empty input) but fixed
  anyway to use `FileManager.default.temporaryDirectory` with a random `UUID` component.
- **Compiler warnings, all fixed**: two redundant `fileprivate` modifiers in `LibraryDetailView.swift`;
  two Swift 6 actor-isolation warnings in `ROMForgeToolbar.swift` (a KVO observer and a
  `willTerminate` notification handler calling a main-actor method without hopping) — both now
  dispatch via `DispatchQueue.main.async`, same pattern the file's own other observers already use.
  Zero warnings remain in either target.

### Changed — the Maintenance subfolder row now shows in the Games panel itself, not a separate popover

jensyleo's own follow-up (2026-09-11): "lo que debe es permitir ver desde la app, en el panel games,
asi este vacio" — replaced yesterday's popover with the same mechanism every other ROM folder already
uses: clicking it sets `selectedRomFolder`, so the Games panel shows it directly (naturally empty,
since nothing there is ever scanned into the audit). New `isSelectedFolderMaintenanceSubfolder` guard
keeps "Scan Folder" disabled specifically for this one folder — donor files matching the DAT by design
would otherwise get silently folded into the system's own audit as if they were part of the real
collection.

### Added — an empty-state message in the Games panel for ANY empty scope, not just Maintenance

jensyleo's own broader follow-up, same day: "si cualquier carpeta esta vacia, debe mostrar un mensaje
en la ventana de game." What started as Maintenance-specific generalizes to every genuinely empty
scope, each with its own explanation instead of one generic line: the Maintenance folder itself, a real
ROM folder with nothing matched yet, an empty "Database" filter, or no scan having run at all.

### Changed — the Maintenance subfolder row (ROM folder list) is now clickable, showing what's inside it

jensyleo's own report (2026-09-11): "doy click a la carpeta MAME [su Maintenance subfolder]... y no me
lo permite, debería permitirme entrar y mostrarme que en este momento está en blanco." Read-only for
WRITES was never meant to mean unclickable — the row now opens a small popover on click with a plain
`FileManager` directory listing (file names, or "This folder is currently empty" when there's genuinely
nothing there yet) plus its own "Reveal in Finder" button. Still deliberately NOT wired into
`selectedRomFolder` — it's never scanned/audited like a real ROM folder, just browsed; this is a
separate, lightweight read of the folder's own contents, nothing to do with the DAT-audit machinery.

### Changed — Settings → Fix → "Find ROMS" now hides its picker when no Maintenance folder is configured

jensyleo's own request (2026-09-11): "esta opción debe estar ligada a la opción de la pestaña General
Maintenance folder — si esta no está configurado (el folder) no debe aparecer como configurable en la
pestaña Fix." The "Search missing ROMs in" scope choice is meaningless without a Maintenance root set
at all — even "+ All ROM Folders" mode still requires the Maintenance subfolder to exist as part of the
search set, so "Repair from Maintenance Folder…" already refused outright with none configured. The
section now checks `MaintenanceFolderSettings.folderURL` and, when unset, shows a plain explanation
pointing to Settings → General → "Maintenance folder" instead of an interactive (but functionally
inert) picker.

### Added — "File Actions": Move to Trash, Delete Permanently, Copy/Move to Folder…

jensyleo's own request (2026-09-11): "cosas de sistema operativo como eliminar y copiar a otra
carpeta... en un boton del menu que se llame File action". New toolbar dropdown "File Actions"
(operates on whatever is selected in the Games table) plus a matching "File Actions" submenu in the
Games table's own right-click menu (operates on whatever's right-clicked): "Move to Trash…" (real
Finder Trash, via `NSWorkspace.recycle` — recoverable), "Delete Permanently…" (irreversible, via the
existing `RebuildOperation.delete` primitive), "Copy to Folder…" and "Move to Folder…" (both reuse the
existing `RebuildOperation.copy`/`.move`, with a plain `NSOpenPanel` destination picker — same pattern
"Rebuild to Folder…" already uses). Every action requires a confirmation dialog and the same
`modificationsEnabled` write-gate as every other Fase 2 action; Move/Delete/Trash rescan the system
afterward, Copy doesn't (the source is never touched). New `LibraryViewModel.moveFilesToTrash`/
`.deleteFilesPermanently`/`.copyFiles`/`.moveFiles`. New `MaintenanceFolderSettings
.isUnderMaintenanceFolder(_:)` (jensyleo's own follow-up, same day: "mover, copiar o modificar en las
carpetas de mantenimiento, no es posible") refuses the WHOLE batch — with a log line AND a real, modal
`NSAlert` (jensyleo's own further follow-up, same day: "no solo debe salir un log sino un mensaje
emergente" — a log line alone is easy to miss) — if any selected File sits inside the Maintenance
folder, checked before any confirmation dialog even opens. Also "Duplicate" (Finder-style "name copy",
"name copy 2", …, via `RebuildOperation.copy`) and "Compress" (packs the selection into a new `.zip`
alongside it, via `RebuildOperation.createArchive`) — jensyleo's own same-day follow-up request. Neither
asks for confirmation first, matching Finder's own behavior for both (never destructive to the source,
unlike Move/Delete/Trash). New `LibraryViewModel.duplicateFiles`/`.compressFiles`.

### Changed — Settings → Fix tab: "Case" section renamed, new "Find ROMS" section; new "Performance" section on General

jensyleo's own requests (2026-09-11): (1) the Fix tab's section holding "Sets case (archive names)"/
"Roms case (entry names)" is renamed from "Fix" to "Case" — it only ever governs HOW a name is styled,
not the toolbar's own "Fix" repair actions. (2) New Fix tab "Find ROMS" section with a "Search missing
ROMs in" segmented picker for "Repair from Maintenance Folder…": "Maintenance Folder Only" (the
original, narrower behavior) or "Maintenance Folder + All ROM Folders" — the latter also searches every
one of the system's own currently-configured ROM folders for a donor, so a rom merely misplaced in a
sibling folder can donate too, not just one deliberately staged in Maintenance. New
`MissingRomsSearchScope` enum (`ROMForgeCore`). (3) New Settings → General "Performance" section with a
real "Number of threads" stepper (0-100; 0 = Auto, the default) overriding `HashingConcurrency
.workerCount(for:)`'s automatic core-count-minus-one policy, used by every scan/hash pass in the app —
started life on the Fix tab, moved to General the same day ("deja esa opcion de performance en
general") since it isn't specific to "Fix" at all. New `HashingConcurrencySettings` (`ROMForgeCore`) so
`HashingConcurrency` can read the same `UserDefaults` key `GeneralSettingsView` writes to, without Core
ever importing the App target. Recommendation, spelled out in the Settings caption itself: leave it at
"Auto" — hashing is CPU-bound, so a value above your Mac's own core count rarely hashes anything
faster; 100 is a generous hard ceiling, not a target worth reaching for on today's hardware. The
stepper wraps instead of clamping (jensyleo's own follow-up report the same day: climbing from 0 to 100
one click at a time was too slow, with no quick way back to "Auto" from the top) — incrementing past
100 lands back on 0/Auto, and decrementing below 0 lands on 100.

### Fixed — a container-level CASE-only mismatch used to report green/"Ok" instead of yellow/"Bad file name" (Games panel), without dragging each correctly-named ROM entry down to "Bad name" too (Roms panel)

jensyleo's own report (2026-09-11), "rezagado de Fase 1": `ROMMatcher.isInClaimedArchive` deliberately
matches an archive to its game CASE-INSENSITIVELY (so a case-mismatched container like "AWBIOS.zip"
is still recognized as `awbios`'s own archive at all, for matching purposes) — but that meant a pure
container-case mismatch, with every entry inside matching its own declared name+hash exactly, was
entirely invisible to the audit: every entry reported `.correct`. New `AuditEntry
.hasContainerCaseMismatch` flags a `.correct` archived entry whose container filename already matches
the game's expected name case-INsensitively (i.e. it's unambiguously meant to be this game's own
container) but differs in exact case; `GameStatusRollup.gameCategory` treats that flag as `.incorrect`
severity for the GAME-level rollup, so the Games panel (one row per File) correctly reads "Bad file
name"/yellow. Two earlier attempts at this fix (both reverted the same day) got progressively closer
but still wrong: the first compared the container's name to the game's name for exact equality
outright, which also wrongly downgraded every legitimate cross-archive `.correct` match — a
Merged-mode clone whose roms live inside its parent's own archive, or a machine whose roms live inside
its BIOS's own archive, since neither container is ever named after the clone/machine's own name at
all, case or no case; the second added the case-insensitive guard but downgraded the entry's own
`AuditStatus` to `.incorrect` directly, which — jensyleo's own follow-up report, same day — also
turned every genuinely well-named ROM inside that same container yellow/"Bad name" in the Roms panel
(one row per rom entry), even though each rom's own name and hash were perfectly correct: a
container-naming problem isn't a rom-naming one. The new flag is deliberately NOT reflected in
`status` itself, so the Roms panel keeps reading every such rom green, while the Games panel — via the
separate rollup — still flags the file. A loose (non-archived) file has no container identity to check
and is unaffected. New SQLite column `has_container_case_mismatch` (schema v24) persists the flag
across app relaunches, same as every other post-scan flag.

### Changed — Maintenance folder is now one folder PER SYSTEM, not one shared by all

jensyleo's own request (2026-09-11): "que se cree un folder por cada sistema que se tenga, ejemplo:
si se tiene MAME y NES, se creen folder así: Maintenance/MAME, Maintenance/NES... la app debe crear
el folder Maintenance y los subfolders." Settings → General → "Maintenance folder" now has "Choose
Location…" (was "Choose Folder…") — you pick a PARENT location, not an already-existing folder to
use as-is; ROMForge creates "<parent>/Maintenance" itself (confirmed first if it doesn't already
exist there) plus one subfolder inside it per currently-configured system, and keeps that in sync
automatically afterward — `LibraryDetailView`'s own `.onAppear` calls the new, idempotent
`MaintenanceFolderSettings.ensureSubfolderExists(for:)` every time a system's detail view opens, so
a system added after the root was already set still gets its own subfolder with no need to revisit
Settings. "Repair from Maintenance Folder…" (`LibraryViewModel
.planRepairFromMaintenanceFolderPreviewCount(system:)`) now scans ONLY that system's own subfolder,
never the whole root — a donor dropped for one system can no longer accidentally satisfy a
different system's missing rom just because they happen to share a hash. A system's own subfolder
also now shows up as a read-only, non-selectable row (lock icon, "Reveal in Finder" only — no
"Remove Folder", no reorder, never wired into `selectedRomFolder`/Fix scoping) in its own "ROM
folder" sidebar list. An existing flat root from before this change keeps working exactly as
before — the migration is entirely lazy via `ensureSubfolderExists`, never a forced one-time
re-setup.

### Removed — "Compare DAT Versions…"

jensyleo's own call (2026-09-11), after reviewing what it actually added beyond a plain rescan: "no
me convence eso de comparar DATS, si no se justifica su uso mejor quitarlo" — its one genuinely
unique value (detecting a game that looks renamed between two DAT versions, via a shared rom) didn't
justify a dedicated toolbar button, its own sheet, and a whole `DATVersionDiff` type for something
used only occasionally (updating to a newer MAME version), especially once "Update Database"
(Settings → Systems → MAME) already forces a full rescan after any DAT change, which surfaces
Added/Removed on its own. Removed outright rather than just hidden — the code is fully recoverable
from git history if this is ever worth reintroducing:
- `App/Sources/DATVersionCompareSheet.swift` (the sheet UI)
- `ROMForgeCore/Sources/ROMForgeCore/Reports/DATVersionDiff.swift` (the comparison logic)
- `ROMForgeCore/Tests/ROMForgeCoreTests/DATVersionDiffTests.swift` (its own test suite)
- The `"compareDATVersions"` toolbar action and `isShowingDATCompareSheet` sheet state in
  `LibraryDetailView.swift`, and its own row in the Help window's "Settings — General" topic.

If reviving this: the rename-detection half (`DATVersionDiff.renamed`) is the one piece actually
worth keeping — a plain re-add of the sheet/button as they were is probably not the right shape a
second time around; consider surfacing "possibly renamed" directly in the Games table instead (e.g.
a status hint on a Surplus row whose content matches a Missing row elsewhere), which wouldn't need a
separate compare-two-files-by-hand step at all.

### Changed — "Export Report…"/"Export Fix DAT…"/"Export List to CSV…" now share one "Export" dropdown

jensyleo's own request (2026-09-11): "Los 3 iconos de export dejarlo en uno solo que se despliegan
las opciones como en el de FIX" — the same one-icon-many-actions consolidation "Fix" itself already
got (2026-09-01), applied to the three export actions, which were still each a separate toolbar
button. `LibraryDetailView.exportSubActions` gathers all three (still individually gated exactly as
before — `onExportCollectionReport` availability, `auditReport`/`cachedGameNodes` state) under one
new `"export"` `ToolbarAction` with `subActions`, the same mechanism `fixSubActions`/`"fix"` already
use for `NSMenuToolbarItem`.

### Changed — "Scan Folder"/"Scan File" now genuinely scope their own disk access

jensyleo's own report (2026-09-11) that "Scan Folder" on one ROM folder still logged (and, on closer
review, actually walked/re-read) every other configured folder too, making it read in the Log
exactly like "Scan All Folders" — traced to a 2026-08-06 decision to always walk and match every
folder regardless of requested scope, specifically to keep cross-folder duplicate/parent-clone
reconciliation correct. After that history was explained, jensyleo explicitly set it aside
("Olvida lo de mi decisión, separa los diferentes tipos de escaneo") in favor of real separation.
Implemented via a new `ScanCache.reconstructedHashedFiles()`: a scoped scan now walks and rehashes
disk ONLY for the requested folder/file, then rebuilds every other folder's already-known files
straight from the persisted scan cache — zero disk access for them — and still feeds the combined
set into the matcher in one pass, so cross-folder correctness (duplicates, parent/clone sharing)
is unaffected. "Scan All Folders" is unchanged. Also fixes "Rescan This File", which shared the
same always-walk-everything path.

### Fixed — "Fix Mismatched Files" never fixed a whole misnamed archive, only entry-level mismatches

jensyleo's own report (2026-09-11), testing the only 2 Fix actions currently enabled: neither did
anything on a genuinely misnamed `.zip` (right content, wrong container filename) — the single most
natural real-world test case for this action. Root cause: `RebuildPlanner.planRepair` only ever
looked at `.misnamed` ROM statuses, which reflect an ENTRY's own name vs. its rom (an archive whose
every entry is individually named correctly for its game never produces a single `.misnamed` match,
even when the CONTAINER's own filename is wrong) — the matcher's own `misnamedArchiveForGameName`
signal for exactly this case existed only for display, never consumed by any Fix action. `planRepair`
now also plans a rename for it. Separately, it also used to plan a bogus rename for a rom whose
content lives inside a zip *entry* (attempting to rename the whole archive to look like one entry's
own name) — the App layer silently discarded those via `partitionArchivedRenames`, but that same
discard would have wrongly swallowed the new, genuine whole-archive renames above too; `planRepair`
itself now skips entry-level mismatches instead, so `partitionArchivedRenames` was removed as dead
(and now-incorrect) weight.

### Fixed — several Fix actions' own completion message was erased by their own verification rescan

Every write action logs its own result ("Removed N useless file(s)", "Repaired N rom(s)...", etc.)
then automatically rescans to verify — but `scan()` clears the whole Log at its own start
(`logLines.removeAll()`), and 7 of these actions logged their result *before* calling that rescan,
so the message was wiped out before ever surviving in the Log's history. Reordered to scan first,
log the result after, matching the one action (`fix()`) that already had this right.

### Fixed — "Scan File"/"Scan Folder" completion line in the Log reported whole-system totals

jensyleo's own report (2026-09-11), right after the scan-separation work above: "Scan File" on
`aliens.zip` correctly logged only that one file being read, but the final "Done in Xs: N correct,
N incorrect..." line still reported counts for the entire system's roms — hundreds of thousands of
them — "esta línea no tiene nada que ver con la acción de scan file." The completion line was built
from the full, freshly-matched report (always whole-system, regardless of scope), not from anything
narrowed to what was actually requested. New `AuditReporter.scopedSummary(in:rescannedPaths:)`
counts only the game(s) the scoped scan actually touched — an unscoped "Scan All Folders" is
unaffected, since it has no narrower scope to summarize.

### Added — "File not found" message for "Scan File"/"Rescan This File"

Scanning a game whose underlying file has since been deleted or moved outside ROMForge now logs
"File not found: <path>" immediately and stops, instead of silently finishing the scan and only
then flipping the row to Missing.

### Added — "Clear Log" button and a 2000-line cap on the Log panel

The Log panel's toolbar now has a "Clear Log" button alongside the existing "Copy Log". The log
also caps itself at 2000 lines, trimming the oldest entries once exceeded, so a very long session
can't grow it without bound.

### Fixed — "Apply Case Policy…" could silently re-case a MISNAMED archive/rom instead of skipping it

jensyleo's own request (2026-09-11) to review "Fix"/"Case" for conflicts, right after merging
"Sets case"/"Roms case" into the one shared pair also used by "Fix Mismatched Files"/"Fix Misnamed
ROMs Inside Their Archives…", surfaced a real, pre-existing gap: `existingAnchor` (shared with
`planCrossSetRepair`/`planConvertToNonMerged`, where a `.misnamed` rom's own file is still a
perfectly good anchor) also let "Apply Case Policy…" act on an archive/rom that's actually
MISNAMED, not just wrongly-cased. For Uppercase/Lowercase/Capitalized, the transform is applied to
the file's CURRENT name — for a genuinely misnamed one, that current name is exactly what's wrong,
so "re-casing" it only ever produced a differently-cased version of the wrong name (e.g.
`wrongname.zip` → `WRONGNAME.zip`), silently leaving the real mismatch untouched while looking like
something happened. Both planner functions now require a genuinely `.correct` anchor/rom —
skipping a misnamed one entirely, leaving it for the actual Fix action to correct instead.

### Fixed — "New Window" (⌘N) could open a second, confusingly-duplicate copy of the main window

`LSMultipleInstancesProhibited` already stops a second, separate ROMForge *process* from
launching, but SwiftUI's `WindowGroup` still adds its own "New Window" command by default — nothing
had ever removed it. jensyleo's own report (2026-09-10), with a screenshot of exactly this: two
full windows open at once, both showing the same system/state (they share the same app-wide
store). ROMForge has exactly one meaningful main window per launch — there's no per-document
concept a second one would even make sense for — so "New Window" (and ⌘N) is removed entirely now
rather than left as a way to open a redundant, confusing second copy.

### Changed — merged the duplicated case-style settings into one shared pair

"Fix files to"/"Fix ROMs to" (added 2026-09-09 for "Fix Mismatched Files"/"Fix Misnamed ROMs Inside
Their Archives…") and "Sets case"/"Roms case" (the older, separate settings for "Apply Case
Policy…") sat side by side in Settings → Fix, four nearly-identically-worded pickers doing two
related but distinct jobs. jensyleo's own report (2026-09-10): "fisiona eso en un solo grupo de
configuraciones, es casi lo mismo." Now a single "Sets case"/"Roms case" pair governs both — the
two "Fix" actions treat `.dontTouch` as `.datafileCase` (a real mismatch always needs SOME rename),
while "Apply Case Policy…" keeps `.dontTouch`'s original meaning (leave an already-correct name
alone). Two settings instead of four, each doing one job in two related contexts rather than the
same job duplicated under two different names.

### Fixed — Fix actions ignored the selected ROM folder, acting on the whole system instead

"Scan Folder" already scopes to whichever specific "ROM folder" is selected in the sidebar; every
Fix action did not — standing on one folder (e.g. NEOGEO) and running "Fix Mismatched Files" or
"Fix Misnamed ROMs Inside Their Archives…" acted across every configured folder in the system
regardless. jensyleo's own report (2026-09-10): "estoy en la carpeta NEOGEO, busca que haga las
acciones donde uno se ubica, no en todo lado." Both currently-enabled Fix actions now restrict
their planned operations to files physically inside the selected folder (a `nil` selection —
"Database" or nothing picked — still means the original, unrestricted, whole-system behavior). The
same restriction needs applying to each remaining Fix action as it gets enabled for testing.

### Fixed — critical: "Fix Mismatched Files" could silently rename nothing at all

A single `try RebuildExecutor.execute(eligible)` call ran every planned File rename as ONE batch —
the odd one out among every other Fix action in the app, which already execute their own
operations one at a time. The first genuine failure in that batch (e.g. a real destination
collision) aborted every rename queued after it in the same run, with nothing distinguishing "no
File actually needed fixing" from "N were eligible and none of them ran because the first one
collided." jensyleo's own report (2026-09-10): "No está renombrando los archivos, eso es lo que
pasa." Now executes each rename independently and reports real success/failure counts — one
mismatched File failing to rename no longer blocks every other one in the same run.

### Added — configurable "Maximum subfolder depth" (Settings → General)

`FolderScanner.maxSubfolderDepth` used to be a hardcoded constant (`1`, covering the common
`<system>/<game>/<file>` layout) — jensyleo's own report (2026-09-10): a real BATOCERA export
nested TWO extra levels above the game folder (`<system>/BATOCERA/<game>/<file>`), silently
skipping every file in every one of those games with no way to reach them short of physically
reorganizing the folder first. Now a real, mutable setting (1–5, default unchanged at 1) applied
at launch and on change — raising it is the actual fix for a real folder shaped like this, not a
source change.

### Fixed — Log panel: only one line at a time was ever selectable

`.textSelection(.enabled)` on each Log panel line (separate `Text` views in a `LazyVStack`) only
ever let you select text WITHIN one line — SwiftUI doesn't merge them into one continuous,
drag-across selection the way a real multi-line text view would; a drag spanning several lines
silently dropped part of the selection. jensyleo's own report (2026-09-10): "eso de que me deje
seleccionar algunas partes sí y otras no del log no está bien." Replaced with a real, read-only
`NSTextView` (`LogTextView`) — selecting (and ⌘C-copying) an arbitrary range spanning any number
of lines now works exactly like every other macOS text view.

### Added — "Copy Log" button

`.textSelection(.enabled)` on each Log panel line only ever lets you select text WITHIN one line
at a time — SwiftUI doesn't merge separate `Text` views in a `LazyVStack` into one continuous,
drag-across selection the way a real multi-line text view would. jensyleo's own report
(2026-09-10): copying the log out to troubleshoot something needs the whole thing, not one line at
a time. A small toolbar button (and a right-click "Copy Log" on the panel itself) now copies every
line to the clipboard in one action.

### Fixed — "Fix Mismatched Files" log message read like a missing feature, not a pointer to the right action

Renaming a misnamed rom whose content lives as an ENTRY inside an otherwise-correctly-named
archive (the overwhelmingly common case for a MAME zip-per-game layout) is deliberately skipped by
this File-level action — renaming the WHOLE archive to one entry's own name would corrupt it. The
skip itself was already correct; the log line describing it ("left as-is (not supported yet)")
read as if the whole capability were missing, when the right tool ("Fix Misnamed ROMs Inside Their
Archives…") already exists and handles exactly this. Reworded to name that action directly instead
of implying nothing can be done, and downgraded from `logError` to `logWarning` — a File that
genuinely doesn't need this action isn't an error.

### Added — configurable case style for "Fix Mismatched Files" / "Fix Misnamed ROMs Inside Their Archives…"

Two new Settings → Fix pickers, "Fix files to" and "Fix ROMs to": Datafile Case (the DAT's own
exact case, the default — identical to the previous behavior), Uppercase, Lowercase, or the new
Capitalized (Title Case) `FileCasePolicy` option. Always derived from the DAT's own declared name,
never from the file's current wrong one — a mismatched name is exactly what's being fixed, so
transforming *its* case would just produce a differently-cased version of the wrong name.
Deliberately separate settings from "Sets case"/"Roms case" (which govern the unrelated "Apply
Case Policy…" action, re-casing names that are already otherwise correct) — jensyleo's own report
(2026-09-09) of configuring the wrong one and expecting it to affect "Fix Mismatched Files" is
exactly the confusion two clearly-separated settings resolve honestly, instead of one setting
trying to do two jobs.

Caught by a new unit test before shipping: Swift's own `String.capitalized` title-cases a whole
filename including its extension (`"game.bin"` → `"Game.Bin"`) — not what "Capitalized" should
mean for a filename. Fixed to title-case only the base name and keep the extension lowercase.

### Fixed — clicking a Fix action before a real rescan silently did nothing

Opening a system with saved results from a previous session restores its `auditReport` for
display immediately, but never the underlying `matchReport` every write action actually needs —
there's no serialized form of it to restore. Every Fix action used to write "Scan first." to the
Log panel and stop, easy to miss entirely, while its own toolbar button stayed enabled
(`auditReport != nil`) the whole time with nothing indicating anything was wrong. A first pass
disabled the buttons instead — jensyleo's own immediate follow-up report: a silently-disabled
button "no es intuitivo" either, with no explanation of why. Settled on the button staying
enabled and every write action's own preview/execute function (20 call sites, both halves of all
11 write actions) now popping a real, visible `.alert` ("Scan Required") the moment it's clicked
without a live `matchReport` — the one place both reports actually agreed a message needed to be.

### Documentation — in-app Help now covers all of Fase 2

`Help → ROMForge Help` only ever documented Fase 1 (the read-only audit) — every rebuild/repair
write action added since (the whole "Fix" toolbar dropdown, the write-access gate, the Maintenance
folder, Settings → Fix's policies, Settings → Systems, adding a system, playing in MAME, exporting)
had nowhere in-app explaining it. Rewrote/expanded `HelpView.swift` to cover the app end to end,
and corrected one stale claim found along the way ("Verify ZIP Integrity" was documented as a
toolbar button; it's actually a game's right-click context menu item).

### Added — optional, read-only "Maintenance folder" (Fase 2)

A new, entirely optional, global setting in Settings → General: a folder the user drops new or
extra ROM dumps into over time. ROMForge only ever *reads* from it — nothing is renamed, moved,
or deleted there, ever. A new "Repair from Maintenance Folder…" action (Fix menu) scans it and
uses it to fill in `.missing` roms elsewhere in the currently scanned collection, matching purely
by content (size plus whichever hash both sides declare), never by filename. Distinct from
"Repair from Sibling Sets…", which only ever borrows from within the same scan (a parent/clone
pair); this looks at an independent, external folder instead. Left unset by default — a user who
already manages their own donor folder outside ROMForge isn't required to use this at all.

### Fixed — critical: case-only rename always failed on the default macOS volume

Caught by finally running the automated test suite (a stale, hours-old SwiftPM lock had been
silently queuing every `swift test` invocation this whole session — see below) before manual
testing began. Every Fase 2 Step 9 "Sets case" rename to Uppercase/Lowercase would have failed
on any real Mac: the default APFS volume is case-insensitive-but-case-preserving, so
"game.zip" and "GAME.zip" are the same file — `RebuildExecutor`'s own pre-rename "does the
destination already exist" collision guard saw the source's own path (under its current case)
and refused the rename as a false collision, on every single attempt. Fixed by exempting a
same-path-different-case rename from that guard specifically; a genuine cross-file collision
is still rejected exactly as before.

### Fixed — Settings window reopening automatically on the next launch

jensyleo's own report (2026-09-01): quitting the app while Settings was open reopened it
automatically the next time the app launched. Caused by macOS's own window state restoration
("Resume") — a plain `NSWindow`'s `isRestorable` defaults to `true`, and this window (a
hand-built `NSWindow`, not a SwiftUI scene) never opted out. Set `window.isRestorable = false`
in `AppSettingsWindowController.show(store:)` — this window is always rebuilt fresh from
`SystemLibraryStore` anyway, so restoring an archived copy of it never made sense, and doing so
also broke the window's own "app-modal sheet" design (a restored copy has no sheet parent to
attach to). Verified live: quit while Settings was open, relaunched, confirmed it no longer
reopens.

### Added — Fase 2 Step 4 "Merged" direction completed: Merge Clones

New toolbar action "Merge Clones (Merged)…" folds each clone's own unique roms into its
parent's archive, then deletes the clone's whole archive — completing all three merge-mode
directions (Non-Merged, Split, Merged). The only Fase 2 action that deletes a whole archive
rather than one entry; safe by construction, not by a separate verification pass:
`RebuildPlanner.planConvertToMerged` puts every `.addEntryToZip` for a clone BEFORE that
clone's own `.delete`, always last, in one operation group — `RebuildExecutor.execute(_:)`
runs a group strictly in order and stops at the first failure, so the delete can only run once
every add before it has already succeeded. A clone whose own archive also holds an
unaccounted-for surplus file, or a hash-mismatched/nodump rom, is skipped entirely rather than
risking silent data loss. 4 new tests cover the successful merge, the critical failure-safety
case (a collision aborts the group before the delete, clone survives), and both skip guards.

### Added — Fase 2 Step 8: Handle Corrupted Files

New toolbar action "Handle Corrupted Files…" applies the "Corrupted files" policy (Don't
Touch/Delete/Move to) configured in Settings → Fix to every rom `ZipIntegrityAuditor` confirms
is internally corrupt. `RebuildPlanner.planCorruptedFilesPolicy` bridges Fase 1's read-only
`AuditReport` to Fase 2's write-capable `RebuildOperation`s via `AuditReporter.generate(from:)`
(itself already built straight from `MatchReport`) — the bridging gap previously cited as
blocking this is closed. "Move to" extracts the entry to a quarantine folder before removing
it from its archive; "Delete" removes it directly. Settings → Fix's "Corrupted files" policy
and its "Move to" folder picker are now wired.

### Added — Fase 2 Step 9: Apply Case Policy

New toolbar action "Apply Case Policy…" renames archive filenames ("Sets case") and/or rom
entry names inside a zip ("Roms case") to match whichever `FileCasePolicy` (Don't
Touch/Uppercase/Lowercase/Datafile Case) is configured for each independently in Settings →
Fix. `RebuildPlanner.planApplySetsCasePolicy`/`planApplyRomsCasePolicy` reuse the exact
rename/add-then-remove machinery Steps 3/4/6/7 already built. Both policy pickers in Settings
→ Fix are now wired (previously "not yet connected"). `CorruptedFilesPolicy`/`FileCasePolicy`
moved from the App target into `ROMForgeCore` so `RebuildPlanner` can plan directly from them.

### Added — Fase 2 Step 4 "Split" direction: Strip Redundant ROMs

New toolbar action "Strip Redundant ROMs (Split)…" removes a rom from a clone's own archive
once its parent already has the exact same content correctly — the inverse of "Make
Self-Contained…" (which only adds; this one only removes, and only a clone's own copy, never
the parent's). `RebuildPlanner.planConvertToSplit` reuses `RebuildOperation.removeEntryFromZip`
from Step 7. Closes the entry-removal gap that previously left "Split" undocumented as blocked
— `Archive.remove(_:)` already covers exactly what this needed. "Merged" (fold a clone's roms
into the parent AND delete the clone's whole archive) remains unimplemented — a genuinely
higher-risk, multi-step, non-atomic sequence not yet designed.

### Added — Fase 2 Step 6: Rename ROMs Inside Archives (entry-level)

New toolbar action "Rename ROMs Inside Archives…" renames a misnamed rom ENTRY inside an
otherwise-correctly-named `.zip` — the entry-level half of "Rename files/roms" ("Fix Misnamed
ROMs" already handles the archive-level half). `RebuildPlanner.planRenameRomsInArchive`
implements this as add-then-remove (add the bytes under the new name first, then remove the
stale old-named entry), reusing `RebuildOperation.addEntryToZip`/`.removeEntryFromZip` from
Steps 3/4/7. Settings → Fix's "Rename roms inside archives" toggle is now wired.

### Changed — Fase 2 write actions consolidated under one "Fix" toolbar dropdown

Every Fase 2 write action ("Rebuild to Folder…", "Repair from Sibling Sets…", "Make
Self-Contained…", "Remove Useless Files…") previously had its own separate toolbar button —
now they all live as menu items under a single "Fix" dropdown button, alongside "Fix Misnamed
ROMs" (the original action). New `ToolbarAction.subActions` support in `ROMForgeToolbar.swift`
turns a toolbar button into an `NSMenuToolbarItem` when non-empty. jensyleo's own request
(2026-09-01): "no crees un icono por cada fix, crea un submenu en el icono FIX."

### Added — Fase 2 Step 7 completed: entry-level "Remove Useless Files"

Closed a gap from earlier in this same unreleased cycle: a zip-internal unrecognized entry was
being excluded entirely from "Remove Useless Files…" (a conservative choice at the time, since
whole-archive-only deletion was the only capability available). New `RebuildOperation
.removeEntryFromZip` uses ZIPFoundation's `Archive.remove(_:)` under `.update` access mode to
remove exactly that one entry — every other rom sharing the same archive is untouched. Settings
→ Fix's "Remove useless roms inside archives" toggle is now accurate (previously honestly
marked "not yet connected").

### Added — Fase 2 Step 4: Make Self-Contained (non-merged direction)

New toolbar action "Make Self-Contained…" copies in every rom the matcher already found
genuinely present elsewhere in the scan (`.foundElsewhere` — a BIOS/parent's own archive) into
each game's own archive, via `RebuildPlanner.planConvertToNonMerged` + the new
`RebuildOperation.addEntryToZip` (adds one entry into an EXISTING zip using ZIPFoundation's
`.update` access mode, every other entry untouched). Deliberately the only merge-mode
conversion direction offered — "Split"/"Merged" both need to REMOVE an entry from an existing
archive, a central-directory-rewrite capability not built yet (same gap "Remove useless roms"
in Settings → Fix is honestly marked "not yet connected" for).

### Added — Fase 2 Step 1: Rebuild to Folder

Copies (or moves) every matched ROM into `<destination>/<game name>/<rom name>`, organized as
one subfolder per game. Destination picker, operation-count preview, and a confirmation dialog
before anything touches disk. Toolbar action "Rebuild to Folder…", gated behind Write access.

### Added — Fase 2 Step 2: Rebuild as TorrentZip archives

New `RebuildOperation.createTorrentZipArchive` case packs each game's matched ROMs into a
TorrentZip-compliant `.zip` (byte-exact, reproducible output) instead of a plain ZIPFoundation
archive. `RebuildPlanner.planRebuildAsZip` now generates this operation type.

### Added — Fase 2 Step 5: Settings → "Fix" tab (shell + first wired policies)

New Settings tab parallel to ClrMamePro's own Preferences → Fix panel. Every policy from that
panel now has a persisted toggle here (`FixPreferencesSettings`) — Test archives, Rename
files/roms, Remove useless files/roms, Corrupted files policy (Don't touch/Delete/Move to),
Sets/Roms case policy, and further items (Find missing roms, dummy roms, samples, zip comments,
unzip-and-rezip, multiple formats, thread count) shown but visibly disabled with a "not yet
connected" caption until their own underlying infrastructure exists. "Rename files" is wired to
the existing Fix action's rename step.

### Added — Fase 2 Step 7: Remove Useless Files

New toolbar action "Remove Useless Files…" permanently deletes every file the DAT recognizes
nothing about at all (`RebuildPlanner.planRemoveUselessFiles`) — never a file another game's
own archive still needs, never a file whose name matches a declared-`nodump` placeholder. Its
own explicit confirmation dialog, separate from every other Fase 2 confirmation and from the
general Write access gate.

### Added — multi-system UI separation (MAME vs. Console)

`RomSystem.isMAMEStyle`, decided from a fixed Category picker (Arcade/Console/Handheld/PC/Other)
in "Add System" rather than parsed from the DAT — Settings → Systems and the "Database" sidebar
tree now branch by kind, laying the groundwork for real console (e.g. NES) support alongside MAME.

### Added — a dedicated, auto-scanned BIOS folder

Settings → Systems → MAME → "BIOS": pick (or create) a folder, and "Organize BIOS Files…"
(toolbar → Fix) moves every shared BIOS machine's own file there from wherever it's currently
sitting, removing a further redundant copy only once another copy is confirmed safe elsewhere.
Once configured, every scan reads this folder automatically — it never needs to be added as an
ordinary ROM folder, and a BIOS moved there keeps showing Correct, not Missing. Shows up as its
own row (🖥️) at the bottom of the "ROM folder" sidebar list. Dynamic: the toolbar action is only
enabled when the current scan actually found something to organize, its own confirmation dialog
and the Log both list every BIOS touched by name, not just a count. Its own columns: save a
column preset named exactly "BIOS" while this row is selected and it auto-applies/restores
whenever you select (or leave) it.

### Added — Complementary Chips (MAME's own "Device set" concept)

The same mechanism as the BIOS folder above, for MAME's official "Device" concept instead —
shared firmware for a sound DSP, an I/O board, a touchscreen controller, etc., each declared in
the DAT as its own separate device machine (MAME's own documentation: "Device sets contain
reusable circuit designs and their associated firmware that appear across multiple, otherwise
unrelated arcade boards", e.g. NAMCO51.ZIP). Settings → Systems → MAME → "Complementary Chips",
"Organize Complementary Chips…" (toolbar → Fix), its own sidebar row (🧩), same dynamic-enable
and by-name reporting as BIOS. A chip's rom that's genuinely embedded inside a game's own archive
(never its own separate device file — confirmed with real DAT data, e.g. CPS2's own QSound sample
roms) is deliberately never touched; only a rom the DAT models as belonging to a standalone
device machine qualifies (e.g. QSound's real firmware, `dl-1425.bin`, or Sega's `segadimm`).

### Added — Samples folder now auto-scanned too

The configured Samples folder (Settings → Systems → MAME → "Samples") is now automatically
included in every scan and shown as its own sidebar row (🔊), the same convenience as BIOS/
Complementary Chips — no manual ROM-folder entry needed. Deliberately different from those two in
one way: since a sample has no DAT-declared hash to match against (only a name), its content is
excluded from this system's own audit entirely, so selecting this row correctly shows an empty
Games table rather than a table full of spurious "Surplus" rows.

### Added — the MAME executable path is now self-healing

If nothing is configured (including right after using "Uninstall ROMForge…", which resets every
setting by design), ROMForge now automatically finds and persists a real, working `mame` at the
conventional Homebrew path (`/opt/homebrew/bin/mame`) on launch, verified against the real
filesystem — never assumed. "Generate from Installed MAME…" (Update Database, Add System) and
"Play in MAME" no longer silently lose their configured executable.

### Added — "Uninstall ROMForge…" in the Help menu

A real, native uninstall action (confirmation dialog, resets TCC permissions, clears Preferences/
Caches/Saved State/HTTP storage, deregisters from LaunchServices, moves the app to the Trash —
never a permanent delete) — deliberately never touches `~/Library/Application Support/ROMForge/`
(configured systems, scan history, cached DATs).

### Added — visible alerts for "nothing found" and "not configured" (not just the Log)

Attempting a Fix action whose own required folder/toggle isn't configured, or scanning the BIOS/
Complementary Chips/Samples folder and finding it empty, now shows a proper alert ("Configuration
Required" / "Nothing Found") in addition to the existing Log line — both were previously easy to
miss unless the Log panel already happened to be in view.

### Changed — Settings reorganized: MAME-only settings live under Systems → MAME

The Maintenance folder (location, per-system subfolders, its two related toggles), the
"Dependencies"/"Details" chip-visibility toggles, and "ROM folder order" all moved out of
Settings → General/View Options and into Settings → Systems → MAME (or View Options → Panels,
for the reordering-only case) — none of those settings ever had any real effect for a
non-MAME system, or were general app preferences to begin with. "Database" (DAT update) renamed
to "Update Database" and moved to the top of the MAME settings page; the Rom/Bios merge mode
section (previously untitled, just "MAME") is now clearly labeled "Rom/Bios Merge Mode". Panel
Presets (renamed from "Games/Roms table column layouts") now leads the "Panels" tab.

### Fixed — several real bugs found live while building the above

`ScannedFile` now tracks a zip entry's real internal path (`entryPath`/`effectiveEntryPath`),
fixing deletion of `__MACOSX/._*` AppleDouble junk nested inside a real subfolder and a false
"Unknown" rom name for a file that does have one. "Play in MAME"/"Reveal in Finder" and all 9
File Actions functions (Trash/Delete/Copy/Move/Duplicate/Compress/Extract) now correctly require
a prior scan, same as every other write action. The Fix progress bar is unified into one
monotonic 0–100% fraction across all six real phases instead of several independently-scaled
bars. Three Fix actions that never reported real progress (Remove Useless Files/Fix Mismatched
Files/Fix Misnamed ROMs) now do. "Remove Zip Comments…" now refreshes the Games table
immediately. Fixed two related causes of scroll/click hangs on large collections (zip comments
read synchronously off the main thread only on scan completion, not on a plain ROM-folder
selection change) and a "Scan Required" alert that could loop forever once a dynamically-enabled
toolbar action's own `isEnabled` called a side-effecting check on every render.

## [0.2.6] - 2026-09-01

### Fixed — Drag reordering in Settings panels now visually consistent

Fixed ⌘-drag reordering ghost overlay and drop-line indicator landing on different rows in
Form-based lists (Settings → View Options → game fields, 1G1R region priority). Root cause:
a row's own measured frame height doesn't equal the on-screen pitch between consecutive rows
in `.formStyle(.grouped)` — the true distance was calculated and is now used uniformly.
Ghost overlay now positioned on Form level rather than Section level (coordinate propagation
fix). Affects all four reorderable list sites: ROM folder sidebar, Column Presets, game field
order, region priority.

### Added — Write access gate for Rebuild/Repair (Fase 2, Step 0)

New Settings section (General → "Write access") with an explicit toggle protected by a
confirmation dialog explaining file modification implications. `LibraryViewModel.modificationsEnabled`
now reads this gate in real-time from `UserDefaults` (default: disabled). All existing write
protection points (Fix toolbar button, RebuildPlanner entry points) check this gate. Unblocks
Fase 2 implementation when user explicitly enables it.

## [0.2.5] - 2026-08-31

### Added — "Details" column and panel row showing descriptive MAME metadata

Three new badge types show machine metadata from MAME's own `-listxml` attributes:
- **Emulation** (driver status: good/imperfect/preliminary)
- **Display** (orientation horizontal/vertical + type raster/vector)
- **Players** (player count and coin slot count, or free play)

Available as a new Games table column (hidden by default, like Dependencies) and a new row in
the Detail panel (reorderable alongside the existing field order). Fully searchable, togglable
per badge type in View Options. Built atop the same data pipeline as the existing Dependencies
badges; no new scan overhead — parsed fields arrive in the DAT, stored in SQLite, propagated
to the UI.

### Added — "Device machines" filter in the Database tree

New category separates MAME's internal device sub-machines (shared CPU/sound-chip devices,
marked `isdevice="yes"` in `-listxml`) from real playable games. Off by default; enable in
Settings → Systems → MAME → Database tree branches. Usable both in the pre-scan catalog view
and against actual scan results.

### Fixed — Settings window now opens as a sheet modal

Settings was opening as an independent window; clicking outside it would bring the main window
to the front (standard macOS behavior for separate windows). jensyleo's own request: Settings
now uses `NSWindow.beginSheet()` to attach itself as a document-modal sheet, blocking
interaction with the main window until Settings closes. Fixed a race condition in the window-
parent resolution that sometimes left it unset at the critical moment the sheet tried to
attach.

## [0.2.4] - 2026-08-27

### Fixed — path traversal via DAT-sourced rom/game names in the rebuild planner

Security audit finding: `RebuildPlanner.planRepair`/`planRebuild`/`planRebuildAsZip` built
destination paths and zip entry names directly from `<rom name="...">`/`<machine name="...">`
values parsed out of the loaded DAT, with no check that a name was a bare filename rather than a
path-traversal payload (e.g. `"../../../etc/passwd"`). A maliciously crafted DAT could have
steered a rebuild/repair write outside the destination folder the user picked. All three planner
functions now route every DAT-sourced name through a new `RebuildPlanner.safePathComponent(_:)`
before it's ever appended to a `URL`, collapsing any traversal down to its final path component
and replacing a bare `.`/`..` with a safe placeholder. Currently dormant in production (rebuild/
repair stays behind `LibraryViewModel.modificationsEnabled = false` until Phase 2 lands), fixed
now so it can't be missed later. Covered by new regression tests in `RebuildPlannerTests.swift`.

### Fixed — `removeEntries` folder-prefix deletion could match a sibling folder's name

`AuditReportDatabase.removeEntries(systemID:pathPrefix:)` did a raw string-prefix match with no
trailing-separator boundary, so a prefix like `/Roms/MAME` would also match `/Roms/MAME2`. Every
current call site already normalized the prefix with a trailing slash before calling in, so this
was not reachable in practice — now enforced inside the function itself so it can't be
reintroduced by a future caller that forgets to.

### Changed — `FolderScanner` depth computation no longer re-parses the full path per item

Each enumerated item recomputed its folder depth via `pathComponents.count` on the full
standardized path — a needless string-parse and array allocation per file for a number
`FileManager.DirectoryEnumerator` already tracks. Now reads `enumerator.level` directly. No
behavior change; verified against the existing depth-limit test suite.

## [0.2.3] - 2026-08-27

### Added — status-colored verdict fields in the Detail panel

jensyleo's own request, after reviewing a proposal artifact first: fields in the Detail panel
that are themselves a verdict now take the exact same color their row's own status icon already
uses elsewhere (`AuditStatus.tint`) — the game section's "Info", the rom section's own "Info"
and "Dump status" (orange for a DAT-flagged bad dump, dimmed gray for a nodump), and "Family"
(already orange when a clone count is incomplete, unchanged). Every purely descriptive field —
Year, Manufacturer, File name, Size, Clone of, Device refs, Dependencies, and the rest — keeps
the plain secondary gray it always had; color here is spent only where it signals something,
matching how the rest of the app already uses it.

## [0.2.2] - 2026-08-27

### Changed — "Hardware" now heads its own line in the Detail panel's Dependencies row

jensyleo's own follow-up: "Hardware" (the one badge whose detail is itself multi-line — CPU/
Sound/Other, see `GameDependencies.hardwareTooltip`) used to read as "Hardware: CPU: …" glued to
its first sub-line, burying the category name instead of heading its own details. It now gets
its own bolded line, with CPU:/Sound:/Other: underneath — BIOS/CHD keep the compact "Label:
value" they already had (their detail is a single line), and Samples still just prints its bare
label.

## [0.2.1] - 2026-08-27

### Fixed — "Detail panel — game fields" toggles still didn't match the rest of Settings

jensyleo's own report, live, right after 0.2.0 shipped: forcing `.toggleStyle(.switch)` and
`.controlSize(.small)` on the reorderable `List`'s own `Toggle`s stopped them from looking like
checkboxes, but they still didn't match the plain `Form`-hosted toggles surrounding them (now too
*small*, visibly smaller than "Detail panel — rom fields" directly below in the same `Form`).
Rather than keep chasing `List`'s own default control styling, the reorderable `List` is gone —
every field is back to being an entirely ordinary `Form`-hosted `Toggle`, pixel-identical to
every other toggle on this page by construction rather than by matching style overrides, with a
small up/down chevron button pair alongside each row for reordering instead of a drag handle.

## [0.2.0] - 2026-08-27

### Added — Detail panel's game fields are now drag-to-reorder, and "Dependencies" is one of them

jensyleo's own follow-up requests, same day. The field list under Settings → View Options →
Panels → "Detail panel — game fields" is now a plain drag-to-reorder list (macOS `List` +
`onMove`, no separate "Edit" mode needed) instead of a fixed sequence — the saved order applies
directly to the Detail panel itself. "Dependencies" is now one of the rows in this same list
(its own on/off toggle, reorderable like every other field) rather than being unconditionally
appended at the end; which badges show *inside* it once it's on is still the shared toggle set
in the "Dependencies" section above, unchanged.

Two regressions caught immediately, both fixed the same session: a plain `Toggle` inside a
macOS `List` silently renders as a checkbox instead of the switch every other toggle in this app
uses (`.toggleStyle(.switch)` forced explicitly), and a `List`'s own default control scale
renders visibly larger than the same `Toggle` sitting in a `Form` section (`.controlSize(.small)`
forced to match).

### Changed — Detail panel's "Dependencies" row shows full text, no hover required

jensyleo's own request: a table cell has no room for real names inline, so the Games table's own
"Dependencies" column (unchanged, still chips + a hover tooltip) is the right design there — but
the Detail panel has a whole line to itself, so its own "Dependencies" row now prints each
badge's full detail directly (e.g. "Hardware: CPU: Zilog Z80, Sound: Capcom QSound (custom)")
instead of hiding it behind `.help(_:)`.

## [0.1.9] - 2026-08-27

### Changed — Detail panel's game fields now exactly match the Games table's real columns

jensyleo's own correction, screenshotting the Games table's own right-click column menu
directly: the previous "Detail panel — game fields" list (Internal name/Clone of/Year/
Manufacturer/BIOS set/Status) was hand-picked and didn't correspond to that real, already-
customizable column list at all. Replaced with one toggle per real column that menu offers —
File name, Expected file name, Size, 1G1R, Info, Clone of, Required BIOS, CHD, Samples, BIOS,
Year, Manufacturer, Device refs, Clone of (internal name), Family — named and ordered to match
exactly, each showing the identical content its column does (e.g. "Size" is the game's total
archive size, "Info" is the same status text the column's own "Info" shows). "Game name" isn't a
toggle (this panel's own always-shown headline) and "Dependencies" stays governed by the shared
"Dependencies" section above it, same as before.

## [0.1.8] - 2026-08-27

### Fixed — toggling a panel in Settings while the app was already running did nothing visible

jensyleo's own report: "no hay relación entre los toggles y lo que se ve y no se activa ni
desactiva nada." Root-caused live (confirmed the setting itself really was changing —
`defaults read` showed the correct new value immediately — while the main window's display
never updated, even after forcing an unrelated resize; only relaunching the app picked up the
correct layout). The real bug: `AutosavingSplitView.updateNSView` (the hand-rolled `NSSplitView`
wrapper behind every split panel in this app) only ever refreshed an *existing* arranged
subview's own content by index — it never added or removed a subview when the `panes` array
itself changed length, which is exactly what toggling a panel does (`visibleBottomPanes` shrinks
from two panes to one, or back). The stale extra pane just sat there, or the wrong index got
updated, until a relaunch rebuilt the split view from scratch with the current settings.

Now rebuilds the whole arranged-subview list (and resets `Coordinator`'s own restore-tracking
state, which described the previous pane count) whenever `panes.count` actually changes,
matching `makeNSView`'s own initial setup — and, on that path, leaves positioning the new layout
to the existing `onLayout` hook rather than doing it synchronously in the same call, since the
freshly added subviews don't have real, laid-out frames yet at that exact point (confirmed live:
positioning them immediately produced a fully collapsed, blank split).

Pre-existing since Panel Visibility toggles were introduced (2026-08-12) — every panel-visibility
and Dependencies-chip toggle in the app went through this same code path, so this was never
specific to today's Settings-window rework. Verified live, both directions, on the actual
Detail/Log split: toggling Log off now removes it immediately (Detail panel expanding to fill
the freed width), and toggling it back on restores the two-pane split correctly, all without
needing to relaunch or reselect a game.

## [0.1.7] - 2026-08-27

### Fixed — Detail panel's rom fields didn't match the Roms table's real columns

jensyleo's own correction: "la idea es que tenga exactamente los mismos campos que se pueden
configurar en las columnas." The rom half of the Detail panel shipped with its own field set
(Game/Clone of/DAT/Path) that corresponded to nothing — none of those are real Roms table
columns. Now shows the exact same fields as `romsList`'s own customizable columns — File name,
Info, Size, Folder, CRC, SHA-1, MD5, Dump status, Type — each with matching content (e.g.
"Folder" now shows the containing folder's name, same as the column, not the full path this used
to show). "Rom name" and the status icon aren't separate toggleable rows, same as before, since
they're this panel's own always-shown header/tint, not optional fields — matching how the Games
table's own "Game name" column isn't optional either.

## [0.1.6] - 2026-08-27

### Fixed — new app-modal Settings window shipped clipped, with no tab icons

Two real regressions in 0.1.5's move to a plain `NSWindow` for Settings, both jensyleo's own
reports right after installing it. Content was showing up cut off on both edges — `NSWindow
(contentViewController:)` doesn't reliably pick up `AppSettingsView`'s own `.frame(minWidth: 760,
minHeight: 560)` at creation time, so `AppSettingsWindowController` now sets that size directly
(and made the window resizable, so it's never stuck too small). The "General"/"View Options"/
"Systems" tab switcher also lost its icons — a plain `TabView` only gets the icon-over-label
"Preferences pane" look automatic when it's the root content of a `Settings { }` scene, which
0.1.5 stopped using; replaced with a small custom tab bar (`SettingsTabBar`) that draws its own
icon+label buttons directly, so the look no longer depends on which container is hosting it.

## [0.1.5] - 2026-08-27

### Fixed — Detail panel's "game fields" toggles didn't actually do what they looked like

0.1.4 shipped the Detail panel's CHD/Samples/Required BIOS/Device refs as four separate
toggles, under names that just duplicated the existing "Dependencies column" settings — turning
one off didn't affect the other, which read as "no está funcionando." The Detail panel now shows
those four as the exact same "Dependencies" chips as the Games table's own column (same badges,
same tooltips, same filtering), governed by the one existing BIOS/CHD/Hardware/Samples toggle
set — turning one off now hides that chip everywhere at once, table and panel both.

### Changed — Settings → View Options reorganized and documented in-app

Several sections all named their own subset of panels/fields with no indication of which
on-screen area each one actually touched. The "Panels" subtab now opens with a one-paragraph map
of all six panels and where they sit on screen, every panel toggle is labeled with its own
location ("Detail (bottom-left)", "Roms (top-right table)", etc.), and "Dependencies column" is
renamed plain "Dependencies (Games table column + Detail panel row)" now that it governs both.

### Changed — Settings window is now a real app-modal window

jensyleo's own request: clicking outside the Settings window used to just switch focus to
whatever was behind it, letting you interact with the main window while Settings stayed open —
standard macOS behavior for a Preferences window, but not what was wanted here. Settings is now
presented as a genuine app-modal `NSWindow` (`AppSettingsWindowController`, driven by
`NSApp.runModal(for:)`) instead of SwiftUI's `Settings { }` scene, which has no supported way to
do this at all — while it's open, no other window in the app can receive clicks or keystrokes
until it's closed via "Done", Escape, or the red close button.

## [0.1.4] - 2026-08-27

### Added — Detail panel fields are now individually configurable

Another fase-1 loose end, jensyleo's own request: the Detail panel (bottom-left — the selected
game/rom's own info) showed a fixed set of fields with no way to hide any of them, unlike the
Dependencies column's own per-chip toggles. Settings → View Options → Panels now has two new
sections, "Detail panel — game fields" (Internal name, Clone of, Year, Manufacturer, BIOS set,
CHD, Samples, Required BIOS, Device refs, Status) and "Detail panel — rom fields" (Game, Clone
of, DAT, Path, CRC32, MD5, SHA1), each with a per-field toggle and its own "Reset to Defaults" —
same `@AppStorage`-backed pattern as every other panel-customization setting in this app. A
field with no value (e.g. a game with no declared year) is still skipped automatically,
unchanged — these toggles only control fields that DO have a value.

### Added — Log panel lines now colored by message type, not just error/not-error

Another fase-1 loose end: the Log panel only ever distinguished red errors from everything else.
`LogLine` now carries a `kind` (`.info`/`.success`/`.warning`/`.error`) instead of a plain
`isError` flag — green for a whole operation's own completion summary (a finished scan with
nothing needing attention, a clean ZIP integrity check), orange for a problem that didn't stop
the operation (a skipped too-deep subfolder, a results-save that failed even though the scan
itself succeeded, a cancelled scan/DAT load), red for a real failure (unchanged), and the
default color for ordinary progress narration. A scan that finishes but finds incorrect/missing
roms logs its "Done" summary in orange rather than green — a green "Done" would read as
"everything's fine" when it isn't.

## [0.1.3] - 2026-08-27

### Added — real CPU/Sound chip data from MAME's `-listxml`, replacing guesswork

jensyleo's own question: does the DAT actually mark a chip like QSound as a sound device
anywhere? It does — MAME `-listxml` emits a `<chip type="cpu"|"audio" name="...">` element per
machine, entirely separate from `<device_ref>`, with a human-readable name (e.g. "Capcom QSound
(custom)") rather than an internal short name. ROMForge never parsed it before this.

`MAMEListXMLParser` now captures `<chip>`, threaded through `MAMEMachine` → `DATGame` →
`AuditReport`/`GameNode` (including SQLite persistence — schema v20, `cpu_chip_names`/
`audio_chip_names` columns, same wipe-and-rescan pattern as every prior schema bump) into the
Dependencies column's "Hardware" tooltip. When a game has real chip data, the tooltip now shows:

    CPU: Zilog Z80
    Sound: Capcom QSound (custom)

instead of the CPU-only, name-guessing heuristic added in 0.1.2. That heuristic isn't gone — it's
the fallback for a game with no `<chip>` data at all (an older/partial DAT, or a non-MAME format),
so CPU identification degrades gracefully instead of disappearing. `device_ref` names never
covered by `<chip>` still surface under `Other:`.

## [0.1.2] - 2026-08-27

### Changed — Hardware dependency tooltip now splits CPU from other devices

The Dependencies column's Hardware badge previously listed every `device_ref` name from the
DAT as one flat, comma-separated string — meaningful to MAME internals, cryptic to most users.
The tooltip now splits recognized CPU device names onto their own `CPU:` line, leaving
everything else under `Other:`. Matching is against a curated, deliberately incomplete list of
around 60 common MAME CPU short names (case-insensitive) — MAME's `<device_ref>` carries only a
device name, no type, so this isn't sourced from the DAT itself, and an unrecognized name always
falls into `Other:` rather than being silently mislabeled.

Every Dependencies badge tooltip also dropped its restatement of its own chip label — "Requires
BIOS:", "Uses CHD:", "Uses hardware:", "Uses samples" all repeated information already on
screen in the chip itself. Tooltips now carry only the actual names (or nothing at all, for
Samples, which has none). The CHD tooltip's disk count kept, since that's real information the
label alone doesn't carry.

### Security

**Decompression bomb guard for `.7z` archives.** `SevenZipArchiveHasher` used to buffer a `.7z`
entry's fully decompressed output with no size limit, unlike `ZipArchiveHasher`, which has
always aborted a suspiciously over-decompressing entry mid-stream. `SevenZipRunner` now reads
7-Zip's stdout incrementally and aborts the process once output exceeds `declaredSize x 10`
(floor 1 MiB), matching the existing zip guard's heuristic. Verified end-to-end against a real
`7zz` process with a 50 MiB payload compressed to a few KB.

**Argument-injection guard for 7-Zip entry names.** A crafted archive can name an entry however
it likes, including something that looks like a `7zz` command-line switch (e.g.
`-p1234looksLikeASwitch.bin`). `SevenZipArchiveHasher` now passes `--` before both the archive
path and the entry path so such a name can never be parsed as an option.

**Symlinks are no longer followed during a folder scan.** `FolderScanner` now checks
`isSymbolicLinkKey` and skips symlinked files entirely and symlinked directories without
descending into them, closing a path where a symlink planted inside a scanned ROM folder could
have caused ROMForge to read files outside the folder the user selected (e.g. `~/.ssh`, Keychain
files).

### Performance — two more per-frame costs removed from divider dragging

Follow-up to the fix below, after jensyleo reported dragging was better but still slow.
Re-profiled a real drag; with the previous hot spot gone, two new ones stood out and both are
now fixed.

**`AuditReport.worstStatus` was a computed property doing two full-report allocations per
read.** It ran `entries.filter { !$0.isDisk }` — copying every matching `AuditEntry`, with all
the retain/release traffic its stored strings imply — then `.map`ped that into a second array.
`LibraryDetailView`'s header reads it on every body evaluation, and the body is re-evaluated
while a divider is being dragged, so a large MAME report paid that twice per frame. The
profile showed `worstStatus` plus its `AuditEntry` copy/destroy churn as the dominant remaining
cost in ROMForge's own code. `AuditReport` is immutable, so the value is now derived once in
`init` and stored; the derivation itself is also allocation-free (lazy sequences into
`AuditStatus.worst(among:)`, which early-outs on the first `.missing`).

**The saved-layout restore had stopped being one-shot.** Earlier today, while chasing the
persistence bug, the `didApplyRestore` guard that made `applyRestoredLayoutIfPossible` run
exactly once was removed in favour of re-applying whenever the split view's own length
changed. That is correct for the transient-startup-width case it was written for, but it also
means any *nested* split whose length genuinely changes mid-drag — dragging the sidebar
divider changes the width of the side-by-side split inside the detail area — re-read
`UserDefaults` and re-issued a `setPosition` per divider on every mouse-moved frame. It now
locks permanently as soon as an apply lands unclamped, which is the only case where there was
ever anything left to correct.

After both, ROMForge's own frames disappear from a drag profile entirely: `worstStatus` is
gone, and every remaining ROMForge symbol sits at a single sample, with the rest of the time
inside AppKit/SwiftUI's own layout machinery.

Also applied, but explicitly *not* individually verified: each pane's `NSHostingView` now sets
`sizingOptions = []` (a pane's size is dictated entirely by the split view, so measuring the
hosted content's own min/ideal/max sizes and publishing them as constraints is wasted work at
each of five nesting levels) and `clipsToBounds = true`. Both are sound in principle and the
layout was confirmed visually unchanged, but the drag metric turned out to have roughly tenfold
run-to-run variance on an identical build (24, 26 and 261 samples across three runs), which is
far too wide to attribute any improvement to them.

**Still open.** Dragging remains slower than it should be, and the remaining cause is
identified but not yet fixed: the Tables bind `columnCustomization` to `@State` declared on
`LibraryDetailView` itself, so a width-driven column write-back invalidates that whole
~4400-line view once per mouse-moved event, which cascades through `updateNSView` into
reassigning `rootView` on every pane of all five nested splits. Fixing it properly means
extracting each Table and its customization state into its own small child view so the
invalidation stays local — a real refactor of a large file, deliberately deferred rather than
attempted late in a session that has already had to revert unverified changes.

### Fixed — dragging a split divider lagged badly behind the mouse

jensyleo's own report (2026-08-26). Root-caused with a sampling profiler taken during a real
divider drag, after four wrong theories had been tried and discarded — the profile pointed
straight at ROMForge's own code:

    NSHostingView.layout()
      -> AppKitOutlineTableCoordinator.update(to:with:diffRows:diffColumns:)
        -> TableColumnList.visitAll
          -> LibraryDetailView.gameTreeTableContent   ("Clone of" column)
            -> gameDescription(forMachineName:)        116 samples
              -> gamesByName(_:)                        44 samples

`gameDescription(forMachineName:)` resolved a machine name to its human-readable description
by calling `gamesByName(preloadedGames)`, which builds a dictionary of the **entire loaded
DAT** — every game, each keyed by a freshly allocated `lowercased()` string. That is a
per-call rebuild, and the call sits inside the "Clone of" column's own content closure, so it
ran once per visible row, on every table layout pass. Dragging a divider re-lays the table out
on every mouse-moved event, which made each frame cost (visible rows x whole DAT): on a full
MAME set, tens of thousands of dictionary insertions and twice as many string allocations per
row, per frame. The divider could only advance once the main thread finished all of it, which
is exactly the "doesn't follow the mouse" symptom.

Fixed by indexing the DAT once into a `GamesByNameCache` and rebuilding it only when the
underlying game list actually changes, turning the per-row work into a single dictionary
lookup. It is a plain reference-type cache rather than `@State`, matching the existing
`ZipCommentCache` in the same file, because it is filled while the view body is being
evaluated and mutating SwiftUI state mid-render is undefined behavior.

Measured on a real drag, before and after, with `sample(1)`: time in the AppKit layout /
CoreAnimation transaction-flush path dropped from 506 samples to 6, and both
`gameDescription(forMachineName:)` and `gamesByName(_:)` disappeared from the profile
entirely. The bug predates this session (the "Clone of" column has resolved descriptions this
way since 2026-08-17); it was not introduced by the split-persistence work below, which was
investigated first and cleared by measurement.

### Fixed — split panel sizes not surviving a relaunch, and dividers lagging behind the mouse

jensyleo's own report (2026-08-26): shrinking a split view panel worked on screen, but closing and reopening the app brought it back noticeably bigger than left. Chasing it turned up a second, related problem — dragging any divider lagged visibly behind the mouse — and both trace back to the same place.

**Root cause.** `splitViewDidResizeSubviews` persisted the layout on *every* resize notification `NSSplitView` sends, and most of those have nothing to do with the user: this view's own initial arrangement at launch (logged live as `[0.173, 0.825, 0.0]` — the right pane at literally zero width), every window resize, and the teardown passes as a window closes. Any layout AppKit settled on by itself was written straight over the proportions the user had chosen, and the next launch faithfully restored *that*. The startup case did the most damage: the split view's first non-trivial width is a transient one (measured ~868pt) narrower than its real final width (~1438pt), and a saved fraction that is perfectly valid at the real width can compute below a pane's minimum at the transient one, where `setPosition` silently clamps it — so what got persisted was the clamped layout, not the user's.

**Fix.** Saving is now gated on the user actually dragging a divider. That is detected exactly: `NSSplitView` runs its divider drag as a modal event-tracking loop inside `mouseDown(with:)`, so the whole drag sits between an override setting a flag and `super` returning at mouse-up, with a final save once it ends. (`splitView(_:constrainSplitPosition:ofSubviewAt:)` was tried first, being documented as a drag-time callback — logging showed AppKit also calling it during the initial arrangement at launch, with no mouse involved, which was enough to persist the degenerate startup layout.)

With the stored value guaranteed to be something the user chose, restoring needs no timing heuristic: it re-applies whenever the split view's own length changes, reading the saved value fresh. A transient launch width applies clamped and harmlessly; the real width that follows re-applies correctly, with nothing persisted in between to poison the next launch. A drag never changes the split view's own length — only how that length is divided — so this cannot fight a drag either.

**On the lag.** Two intermediate attempts at the persistence bug used timing instead. The second deferred the restore through `DispatchQueue.main.asyncAfter` scheduled from `layout()`, and that is what introduced the drag lag: `layout()` runs on every layout pass, and `DispatchWorkItem.cancel()` does not remove an already-scheduled `asyncAfter` from the queue — it only makes the block a no-op — so every pass left another timer behind to wake the main queue at its own deadline, burying the run loop AppKit drives its modal divider-tracking loop on. The current fix uses no timers at all, so that pressure is gone.

Ruled out along the way, by measurement rather than reasoning: per-frame `UserDefaults` writes during a drag (timed at ~0.3ms, and debouncing them changed nothing — reverted); the restore repositioning the divider mid-drag (logged `setPosition` calls during an instrumented drag: zero); and an apparent ~180ms per SwiftUI body re-evaluation, which turned out to be `osascript` invocation overhead in the test harness rather than app work, and is withdrawn. A further harness correction matters for anyone re-testing this: editing `com.jensyleo.romforge.plist` directly (via `PlistBuddy`/`plutil`) races `cfprefsd`, which serves and later flushes its own cached copy — several early "passing" results were artifacts of reading the file instead of the live defaults. Verification was redone through `UserDefaults` itself, covering launch, activation, a window-resize sweep, a real divider drag, quit, and relaunch: the value now round-trips exactly at every step.

### Fixed — fase 1 leftover: Column Presets now reorderable, Settings window focus restored on close

- **Panel Presets list was read-only** — no way to reorder saved presets except delete and recreate. Now supports drag-to-reorder via SwiftUI's `ForEach.onMove`, with order persisted across launches.
- **"Done" button in Presets sheet didn't return to Settings** — the sheet was dimming the Settings window behind it, and pressing "Done" left the main library window in focus instead. Fixed by matching the Settings window against its actual tab titles ("General", "View Options", "Systems") instead of a literal "Settings" string — SwiftUI's macOS Settings window titles itself after the active tab, not the frame title itself.

### Added — bundled 7-Zip engine, no install step needed for `.7z` scanning

The official `7zz` binary (universal, x86_64 + arm64) now ships inside the
app at `Contents/Resources/Engine/7zz`. `.7z` archives scan and match
correctly with nothing installed on the host system; a Homebrew install
(the `sevenzip` formula) is only ever used as a fallback if the bundled
copy is somehow missing.

### Fixed — a round of real-collection manual testing found several bugs, all fixed

- **`.7z` files were never actually scanned at all** — `CollectionHasher`
  had no dispatch for the `.7z` extension, so every one silently fell into
  the loose-file path and got whole-file-hashed, which can never match a
  DAT rom's own CRC/MD5/SHA1. Wired in properly (`CollectionHasher.hash`
  now expands `.7z` entries via `SevenZipArchiveScanner`/`Hasher`, same
  shape as the existing ZIP path), with a graceful whole-file fallback if
  7-Zip somehow can't be located at all.
- **"Required BIOS" column showed the wrong thing** — it displayed a
  game's own `<biosset>` PCB variant names (e.g. "single"/"multi") instead
  of the actual BIOS machine it depends on. Now resolves the real BIOS
  machine via the DAT's `romOf` chain.
- **A surplus archive could non-deterministically fold into an unrelated
  game's row** (or not) across identical scans, when its filename minus
  extension happened to match some other real DAT game's name (e.g. a
  `.7z` named after a BIOS machine it has nothing to do with). Fixed to
  fold only when it's literally the same physical archive path as that
  game's own matched entries.
- **The "Unknown" archive toggle was a no-op** for genuinely unrecognized
  archives — the filter checked for a legacy status value the code never
  actually assigns anymore.

### Fixed — a round of real-collection manual testing found several "Database"/"ROM folder" bugs, all fixed

This batch came directly out of testing ROMForge against a real, large
MAME ROM collection and DAT.

- **Keyboard focus/arrows didn't work in "Database"** — `.focusable()`/
  `.focused()` were attached to a container that also held the search
  `TextField` as a sibling, which left the real AX focus target an
  ambiguous `group` instead of the list itself. Scoped to just the list
  (a sibling of the search field, not its container) instead.
- **A category header and one of its own selected leaves could both show
  the blue "selected" highlight at once** — the header's own highlight
  now excludes the case where a leaf under it is the real selection.
- **Keyboard navigation in "Database" felt slow**, worst from "All
  games" — two causes, both fixed: every arrow step re-ran a full,
  uncapped recompute (now debounced 80ms), and every sort in the
  tree/table used `localizedCaseInsensitiveCompare` (full ICU collation,
  expensive at ~45,000-row scale) — replaced with a precompute-lowercase-
  once, compare-with-`<` pattern everywhere it mattered.
- **Clicking anywhere on a "Database" row (leaf or category header) didn't
  select it** — unlike "ROM folder"'s own rows, these sit inside a
  `DisclosureGroup`/outline structure, where a plain `.onTapGesture` loses
  the click to the outline view's own native mouseDown handling. Fixed
  with `.simultaneousGesture` instead, which doesn't compete for the
  event. (An intermediate attempt using an overlaid `Button` actually
  caused a genuine app freeze — `NSOutlineView`'s own mouseDown tracking
  loop waits for a mouse-up the `Button` had already consumed — confirmed
  and root-caused via `sample`.)
- **The "Games" table redrew all ~45,000 rows of "All games" on every
  selection change** — now capped at 200 with a "Show more" control,
  same pattern the sidebar tree already used for large categories.
- **Selecting a game with clones was much slower than one without** — the
  clone-family filter used to re-run over the full, uncapped game list on
  every `body` re-evaluation, not just once per click; now cached and
  only recomputed when the family selection or its inputs actually
  change.
- **A category's own highlight/keyboard-position could get "stuck" once a
  game was picked from the "Games" table** — the header's `isSelected`
  and the keyboard nav's own "current position" lookup both required no
  game to be selected at all, which broke the moment a game was chosen
  from the table on the right rather than a sidebar leaf. Both now only
  require that *if* a leaf is visible (category expanded), it isn't a
  double-highlight — a collapsed category with an unrelated table
  selection no longer loses its own highlight or keyboard position.
- **A DAT-declared `nodump` rom (no reference hash exists at all) was
  mislabeled "bad dump in DAT"** — that phrase collapses `baddump` and
  `nodump` into one (used for the "Games with bad dumps" category), but
  the actual label now checks the real distinction and says "nodump" when
  that's what it is. A new, dedicated "Games with nodump" category branch
  (off by default, same as other opt-in branches) was also added so
  these aren't only visible mixed in with genuine bad dumps.
- **Arrow-key navigation never scrolled "ROM folder"** — its rows never
  carried the `.id(url)` a `ScrollViewProxy` needs to find them; the
  `scrollTo` call already existed but was silently a no-op.
- **Opening a category's chevron never scrolled to an already-selected
  game** (e.g. picked from the "Games" table while the category was still
  collapsed) — fixed, including a one-run-loop-tick defer for the
  first-expand/async-cache path, where the target row doesn't exist yet
  in the same update that requests the scroll.
- **Settings only closed on Enter, not Escape** — added.
- **Wildcard search (`*`/`?`) with the wildcard on only one side didn't
  work as "contains"** — `*street` used to require the text to *end*
  exactly there (fully anchored `^...$`), so a real game like "Street
  Fighter II" (which doesn't end with "street") matched nothing. Anchors
  dropped entirely for any wildcard pattern — `*street`, `street*`, and
  `*street*` now all behave the same intuitive "contains" way.

Also added, from the same testing pass: a dedicated "ROM folder" search
field was tried and then removed again at jensyleo's own request (folder
names are few enough, and it duplicated "Database" search's own by-game-
name capability without adding real value); a dead, unused
`scopedEntries` computed property was found and deleted; a full sweep for
other "recomputes the whole DAT on every `body` pass" bugs of the same
class turned up none beyond the ones already listed above.

### Added — CHD (MAME disc) auditing

ROMForge now recognizes and audits `.chd` files (MAME arcade discs — CD
images, hard disks) against a DAT's declared `<disk>` entries, instead of
silently treating every scanned CHD as an unrecognized "surplus" file.
Verification is by each CHD's own header SHA1 (`CHDHeaderReader`/
`CHDMatcher`/`DiskAuditor`) — the same approach RomCenter/ClrMamePro use,
never requiring hunk decompression.

Alongside this, full hunk decompression was also implemented and verified
byte-exact against real MAME CHDs (Capcom CPS3 discs) — not required for
today's audit feature, but needed for any future rebuild/repair/export
work: `zlib`, `LZMA` (via Homebrew's `liblzma`, see README's "Homebrew
dependencies"), and the "cdlz"/"cdzl" CD-composite codecs (including a
from-scratch port of MAME's own Reed-Solomon CD sector ECC reconstruction,
`CDSectorECC`, ported directly from `cdrom.cpp`). The "cdfl" (CD+FLAC)
codec remains unimplemented — no real CHD using it was available to
validate a port against.

### Changed — MAME executable location moved from "General" to "Systems", with a new "Default" button

jensyleo's own call (2026-07-30): every setting about how MAME itself
behaves (which binary, how its sets are laid out) now lives together
under Settings → Systems — the same place more systems will eventually
be configured — instead of split across "General" for no reason tied to
what the setting configures. A new "Default" button next to "Locate…"/
"Clear" fills in the conventional Homebrew install location
(`/opt/homebrew/bin/mame`) directly, so most users never need the file
panel at all.



### Added — a fifth "Unknown" toggle, and the filter order is now Correct, Incorrect, Bad, Unknown, Missing

jensyleo's own call (2026-07-30): genuinely unrecognized archives used to
always show no matter what — now they have their own toggle/count, same
look and philosophy as the other four, just backed by a plain on/off
rather than one of the four real game categories (an unrecognized
archive isn't one of those at all). On by default, so nothing changes
until it's turned off. "Show all" now also re-enables this alongside the
four status toggles.



### Fixed — the "Bad" count included unrecognized archives that aren't actually "Bad"

Real bug found live by jensyleo: the "Bad" filter's own count added in
every genuinely unrecognized ("Unknown game") archive too, so it read
higher than the number of actual incomplete/content-mismatched games
visible with that gray icon. "Bad" now only counts real, known games with
a real problem — an unrecognized archive is a different thing entirely
(gray, not orange) and always shows in the list regardless of any
toggle, with no count of its own to add here.



### Fixed — a "Bad" game (e.g. `gng`) still showed the plain gray "unknown" icon instead of the orange warning

The row icon for a real game's own "Bad" status hadn't caught up with the
new definitions — it still used the same gray question-mark as a
genuinely unrecognized surplus file/archive. jensyleo's own call
(2026-07-30): gray should mean "doesn't match anything known" only — a
real, named DAT game that's merely incomplete or content-mismatched gets
the same orange warning the "Bad" filter button itself already used. The
synthetic "Unknown game" bucket (a truly unrecognized archive) keeps the
plain gray look — that distinction is exactly what gray is for.



### Changed — the four status filters redefined as jensyleo's own game-level definitions

Replaces two earlier, wrong attempts at this same problem (row-level
filtering that hid whole games by accident; then a bolted-on separate
"Bad" toggle). All four are now simple, independent game-level lenses,
filtering which *games* appear in the list, each meaning exactly:
- **Missing**: the game isn't present at all anywhere — meaningful only
  browsing "Database"; a "Rom files" folder is scoped to real files on
  disk, so a wholly-absent game has nothing to scope into there anyway.
- **Correct**: 100% healthy.
- **Incorrect**: a naming problem only — a misnamed file, or found under
  a different game/location than expected — but the content matches
  something real.
- **Bad**: incomplete (some, not all, roms missing) or a rom's content
  doesn't match its declared hash — a real content problem, not a naming
  one (internally still `AuditStatus.surplus`, just relabeled "Bad" here).
A selected game's own ROM detail pane now always lists every one of its
roms, regardless of which of the four are toggled.



### Added — a separate "Bad" filter, and the four status toggles go back to filtering rows, not whole games

jensyleo's own proposal (2026-07-30), after the previous attempt at
tying the four status toggles to which *games* show at all backfired:
turning "Missing" off to declutter a long list of absent-rom rows also
hid every genuinely incomplete game outright, which wasn't the intent.
The four toggles (Correct/Incorrect/Missing/Surplus) are back to their
original job — deciding which individual rom rows a selected game's own
detail pane lists. A new, separate "Bad" toggle now covers the
game-level question instead: on, it shows only games that aren't fully
correct (missing a rom, misnamed, or carrying an unexpected extra file),
using each game's always-true aggregate status, independent of the row
toggles. Off by default — nothing changes until it's turned on.



### Fixed — clicking a status toggle (e.g. "Incorrect") didn't reliably hide/show the games with that status

Real bug found live by jensyleo: the status toggles filtered individual
*rom rows* first, then a game showed up if any of its rows survived — so
a game with a mix of statuses (e.g. mostly Correct, one Incorrect rom)
stayed visible via its Correct rows no matter what "Incorrect" was set
to, and toggling it produced no visible change for that game. Both the
Games table and the "Database" tree now group every game from the full,
un-status-filtered entries first (still scoped by category/folder),
compute its true aggregate status, and only then filter the resulting
*games* by whether that status is currently toggled — so a toggle now
does what it visually promises: hide or show the games that actually
have that status. A shown game's ROM detail pane also now always lists
every one of its roms, not just whichever ones happened to match the
toggles.



### Changed — "Database" now defaults to showing every status at once, like "Rom files" already did

jensyleo's own call (2026-07-30): "Database" used to default to only
"Correct" visible — the exact default that let a real bug (a genuinely
incomplete game reading as fully correct) go unnoticed for a while. Both
contexts now default to Correct+Incorrect+Missing+Surplus all shown at
once; toggling one off to focus on the others is still one click away,
same "Show all" button as before.

### Fixed — a surplus file inside an otherwise-known game's archive could wrongly show as a separate "Unknown game"

Real bug found live by jensyleo: with Correct/Incorrect toggled off,
folding a stray extra file into its actual game's own row (instead of a
separate "Unknown game" bucket) used to check against the *toggle-filtered*
entries — so with the game's own correct/incorrect roms hidden by the
toggle, its archive looked "unknown" and the surplus file got its own
phantom row instead. Now checked against the same toggle-independent
`gameAggregateStatusByName` used for the true-status fix above, so this
decision no longer depends on which statuses happen to be visible.



### Fixed — a game's badge in the Games table could lie about its own status, depending on which status toggles were on

The real root cause of the tree-vs-table mismatch jensyleo caught live
(screenshot: tree correctly red, table still green/"Ok" for the same
game, `gng`): with the "Missing" status toggle off, every missing rom
entry is already filtered out of what `computeGameNodes()` ever sees —
so a genuinely incomplete game (missing 3 real roms) computed as fully
correct, simply because none of its missing rows were still present to
notice. The status toggles are meant to control which individual rom
rows show in the ROM detail pane, not to make a game's own aggregate
badge dishonest. Every game's row now always uses its true,
toggle-independent status (`gameAggregateStatusByName`, the same
always-fresh source the "Database" tree already used) — the tree and
table can no longer disagree.



### Fixed — the ROM detail table's combined "Crc/SHA-1" column never actually showed SHA-1

Real bug found by jensyleo: with CRC32/MD5/SHA1 all enabled in Settings,
the ROM detail table's single "Crc/SHA-1" column only ever displayed the
CRC value — SHA-1 was never reachable at all, reading as if SHA-1 hashing
wasn't really happening even though it was (confirmed: `HashAlgorithms`/
`CollectionHasher`/`ZipArchiveHasher` were all computing it correctly the
whole time — this was purely a column-display bug, not a hashing one).
Split into two real columns, "CRC" and "SHA-1", matching the existing
"MD5" column's own pattern.



### Fixed — "Database" tree could show a stale status color after a rescan

Real bug found live by jensyleo: after rescanning, the Games table
correctly showed a game as red (missing roms), but the "Database" tree
still showed it green — a stale color left over from before the rescan.
A tree leaf's status now always reads from a new `gameAggregateStatusByName`
lookup, computed directly from the current audit report at the same
trustworthy points the Games table's own always-fresh data already is —
never from the tree's own cached node, which is what could go stale.



### Fixed — a device's own real romset could never match, always showing as an unrecognized surplus file

Real bug found by jensyleo: CPS2's `qsound_hle.zip` (a real, correct
archive) always showed gray/unrecognized, in every merge mode. Root cause:
`DATLoader` excluded every MAME `isdevice="yes"` machine from `dat.games`
outright — a device with its own real romset (`qsound_hle`'s one rom is
`merge="..."`-inherited from another device, `qsound`) could then never
have anything to match against at all. Real romset tools (RomVault/
ClrMamePro) do audit a device's own set as its own entry, same as a BIOS —
removed the exclusion; `MAMESetLayoutPlanner`'s existing device-rom-folding
into dependent machines is unaffected either way. Verified against the
real `mame0288.DAT` under the active Un-merged/Split settings: `qsound_hle`
now resolves to exactly one rom (`dl-1425.bin`, 24576 bytes,
`d6cf5ef5`) — matching the real physical file byte-for-byte. 161/161 Core
tests passing (one pre-existing test's expectation updated to match the
corrected behavior).

### Added — rescan just one file, not only whole folders

jensyleo's own request: scanning used to only ever cover a whole folder
(all of "Rom files", or one folder via "Scan Folder") — no way to rescan
one specific game's own archive without rescanning everything alongside
it. A selected game now offers "Scan File" (toolbar) and "Rescan This
File" (right-click), scoped to exactly that game's own physical file —
reuses the existing scoped-rescan merge logic unchanged (already worked
by path prefix, which an exact single file matches just as well as a
whole folder). `FolderScanner` gained `scanSingleFile(_:)` and
`scan(paths:)` (Core) to support scanning an individual file directly,
mixed in alongside whole folders. 161/161 Core tests passing (3 new).

### Added — "Database" categories are now real expandable trees

Each "Database" category (All games, Clones, Bios files, …) can now be
expanded in place to show its actual games as tree children, RomCenter-
style — clicking the category itself still filters the Games table on the
right exactly as before. "All games" specifically nests a clone under its
own parent's row; every other category stays a flat list. Children are
computed lazily, only the first time a category is actually expanded, so
a collapsed category costs nothing extra.

### Fixed — expanding a large category (or toggling a status filter while one was expanded) hung the app

A real bug found live: SwiftUI doesn't lazily virtualize a `DisclosureGroup`'s
content the way it does a `List`'s own top-level rows or a `Table` — a
category with tens of thousands of real games (a full MAME DAT's "All
games" is ~43,000) rebuilding its entire row list in one go (which is
exactly what happens when the underlying audit data changes while that
category is expanded) pegged a core at 100% for minutes, reading as a
crash. Every category now hard-caps at 200 rows (a parent's own clone
children too), with a plain "…and N more — use the Games table for the
full list" notice instead of the rest.


### Changed — Un-merged is now strict: a game's rom is never borrowed from another archive

jensyleo's own definition of Un-merged (2026-07-28): every game's own
archive must be fully self-contained — clone, bootleg, parent, or any
other variant, it must never "need" a rom that actually lives in a
different game's file. The existing renamed-whole-archive fallback (a
game whose own archive is absent can still resolve its roms from some
other, unclaimed archive that happens to contain matching content — meant
for the case where the user renamed the whole archive) stayed available
for Split/Merged, but is now disabled entirely under Rom merge mode
Un-merged. `DATFile` carries which merge mode built it
(`DATLoader.datFile(from:mode:biosMode:)`); `ROMMatcher.match` reads it
and, when `.nonMerged`, scopes every game's candidates down to files
genuinely inside its own archive only. Two new regression tests added
(`ROMMatcherTests.swift`).

### Changed — Bios merge mode default is Split again, not Un-merged

jensyleo's own call (2026-07-28): the Un-merged/Un-merged combination set
the previous day was only meant as that session's manual-testing starting
point, not a permanent choice. Bios merge mode now defaults back to
`.split` (BIOS kept as its own separate archive) — the more common
real-world convention. Rom merge mode stays `.nonMerged` by default. The
running app's current `UserDefaults` were also set directly to match, so
this takes effect immediately without needing a "Restore Default
Settings" click.

### Added — MAME failure reason surfaces in ROMForge instead of silently returning to the app

jensyleo's own report: launching a non-working game in MAME made it quit
back to ROMForge immediately with no explanation at all. `MAMELauncher`
now captures MAME's own stderr and, only when it exits with a non-zero
status, shows that output in ROMForge's own error banner — MAME's stderr
already names the real reason (bad dump, unemulated protection, etc.); it
used to just vanish with the process. A normal, clean quit (status 0)
still shows nothing, same as before.

### Added — a real progress bar for "Comparing against the database…"

`ROMMatcher.match` gained an optional, throttled progress callback over
its own expensive phase (computing per-game candidate files against a
large DAT's hash indices) — the "Comparing against the database…" overlay
now shows a determinate bar with a live games-processed count instead of
a bare spinner for however long that phase takes on a large DAT.

### Changed — Settings tab order: General first, then Systems

jensyleo's own call — General is the more commonly touched tab.

### Added — a way to remove an already-added ROM folder

The "Rom files" tree only ever offered "Add Folder…" — right-clicking a
folder there now offers "Remove Folder" too.

### Fixed — Un-merged CPS1 clones (and any clone whose parent owns an unrelated alternate revision at the same PCB slot) were wrongly reported red

Real bug found against a real MAME 0.288 dump, reported by jensyleo:
CPS1's `sf2ee` clone (and its whole `sf2e*`/`sf2u*`/`sf2j*` family) showed
red under Rom merge mode "Un-merged" — missing, wrong-named roms — even
though every one of those games runs fine in real MAME 0.288 with the
exact same files. Root cause: `MAMESetLayoutPlanner.nonMergedGame` built a
clone's required-rom list by blindly unioning *every* `merge=`-less
("own") rom from every ancestor in the parent chain. But a parent doesn't
just own genuinely shared content — it can also own its *own*, completely
unrelated alternate revision of a rom at the very same region/offset a
clone fills with a different revision of its own (confirmed against the
real DAT: parent `sf2` owns six maincpu roms named `sf2e_30g.11e` etc.,
while clone `sf2ee` separately owns a different six, `sf2e_30e.11e` etc.,
at those same offsets — alternates, not shared content). The old code
required both, demanding a rom from the parent that could never exist in
the clone's own archive. Fixed: a clone now only inherits an ancestor rom
it actually references by its own `merge="name"` attribute, looked up by
that exact name — never a blanket copy of everything the ancestor happens
to own. Regression test added (`MAMESetLayoutPlannerTests.swift`)
reproducing the exact shape of the bug; verified against the real
`mame0288.DAT` + a real CPS1 folder via a temporary `romforge-cli`
extension (reverted after use) — every previously-red `sf2e*`/`sf2u*`/
`sf2j*` clone now matches cleanly.

### Changed — global MAME merge mode defaults to Un-merged/Un-merged, as the starting point for this session's manual testing

Bios merge mode's default changed from `.split` (BIOS kept as its own
separate archive, the more common real-world convention) to `.nonMerged`
(BIOS folded into every dependent game's own archive too) — jensyleo's own
deliberate choice: fully Un-merged on *both* axes is the combination this
session's manual testing pass (`DEVELOPER-NOTES.txt`) starts from. Rom merge mode
was already `.nonMerged` by default. The running app's current
`UserDefaults` were also set directly to match, not just the fallback
default, so this takes effect immediately without needing a "Restore
Default Settings" click.

### Changed — MAME's Rom/Bios merge mode is now one global setting, not per-system

- jensyleo's own call, after seeing two systems (`mame0288`, `mame0287` —
  comparing two MAME versions) each needing the same merge mode
  configured separately in Settings → Systems: this was never really a
  per-*DAT* preference — it's "how do I want MAME sets laid out on disk",
  which doesn't vary by which MAME DAT happens to be loaded. Decoupled
  entirely.
- `RomSystem` no longer stores `mergeMode`/`biosMergeMode` at all (old
  saved systems still decode fine — the fields are just ignored now, per
  the same legacy-compat pattern already used for older abandoned
  designs). Settings → Systems now shows a single fixed "MAME" entry
  instead of a per-system list, with the same Rom/Bios merge mode
  picker — bound to a new global `MAMEMergeModeSettings`
  (`UserDefaults`-backed, same pattern as `HashAlgorithmSettings`) —
  applying to every MAME system uniformly. `AddSystemSheet` no longer
  asks for merge mode when creating a system.
- `LibraryViewModel` reads `MAMEMergeModeSettings.current`/`.currentBios`
  wherever it used to read `system.mergeMode`/`.biosMergeMode` — the
  per-system `DATCacheKey` still naturally invalidates/reparse when this
  global setting changes, no extra invalidation logic needed.


### Fixed — "Play in MAME" stayed disabled even with a real MAME configured

- Reported directly by the user: the button/context menu item appeared
  but never became usable. Root cause #1: `MAMELaunchSettings
  .executablePath` was simply never set yet (no UI action had configured
  it) — set directly to the user's real Homebrew install
  (`/opt/homebrew/bin/mame`) to confirm.
- Root cause #2, per jensyleo's own follow-up call: the feature was also
  gated on `viewModel.datHeader?.name == "MAME"` — the currently-loaded
  DAT's own header name, which depends on transient load state and isn't
  necessarily populated by the time it matters. Decoupled entirely per
  jensyleo's direction: every configured system is now treated as MAME
  for this feature, regardless of which DAT is currently loaded — if more
  than one system/DAT happens to be MAME, "Play" applies to all of them
  uniformly, with no per-system distinction. A non-MAME system's game
  name simply won't resolve as a real MAME machine name — MAME's own
  error surfaces that, same as it already does for an incorrect/missing
  set.

### Docs — README now lists every source jensyleo has shared, DAT and metadata alike

Added a "DAT sources" section (MAME's own `-listxml` output,
[progettosnaps.net](https://www.progettosnaps.net/index.php)/its
[MAME DAT downloads](https://www.progettosnaps.net/dats/MAME/), No-Intro,
TOSEC, Redump, MAME's own docs/links) plus a separate "Metadata/artwork
sources" section for every site from `TODO.md`'s "Research — not
started" list that *isn't* a DAT source (Arcade Database, MobyGames,
TheGamesDB, IGN, GiantBomb, Hardcore Gaming 101, Internet Archive,
ScreenScraper, and the still-unclear `github.com/opengood`) — kept
separate from the real DAT sources above since none of these can verify a
ROM against, only supply metadata/artwork for the not-yet-built scraping
feature. Added a third section, "Development references" — the sites/
projects (MAME's own source, Logiqx's DTD, ClrMamePro/RomCenter/RomVault's
own docs and forums, libretro-database, libchdr, AntoPISA/
MAME_SupportFiles, Batocera.linux) jensyleo originally shared at this
project's start and that its own `DEVELOPER-NOTES.txt` research write-ups already
cite throughout — consolidated in the README as one list, pointing back
to `DEVELOPER-NOTES.txt` for the full citations/context behind each. Added a fourth
section, "MAME ecosystem resources" — a much broader reference matrix
jensyleo shared covering the whole MAME ecosystem (official project,
game databases, arcade hardware, ROM management tools, frontends,
artwork/multimedia, flyers/manuals, history/support `.dat`/`.ini` files,
cheats, high scores, forums), explicitly noted as a reference list rather
than ROMForge dependencies — most of it (frontends especially) isn't
something ROMForge integrates with or ever will, consistent with this
README's own "never becomes a launcher/frontend" stance. Entries already
linked elsewhere in the README aren't duplicated.

### Added — "Play in MAME": launch the selected game directly in MAME to test it

- jensyleo's request, implemented: a real `mame` executable (never a
  bundled/vendored copy) can now be located once in Settings → General,
  and from then on the selected game can be launched straight into MAME
  itself — from a "Play" toolbar button, or right-click → "Play in MAME"
  on any game row. Deliberately MAME-only for now (gated on
  `viewModel.datHeader?.name == "MAME"`, the same signal
  `DATLoader.datFile(from: MAMEDataset)` already sets, so no new
  per-system field was needed) and entirely opt-in — both entry points
  stay disabled until a real, executable `mame` binary is configured, and
  neither is shown at all for non-MAME systems (Logiqx/software-list
  DATs).
- Invocation: `mame <shortname> -rompath <folders>` — the game's own DAT
  `name` (never its human-readable description) as the shortname, and
  every one of the system's configured "Rom files" folders joined with
  `;` on `-rompath` (MAME's own multi-path search convention), so MAME
  itself resolves parent/clone/BIOS archives across all of them
  regardless of which merge mode they're laid out in.
- New `MAMELauncher` (App layer, not Core — this is a real side effect,
  launching an external process, not something `ROMForgeCore` should
  know about) + a `MAMELaunchSettings` reader mirroring the existing
  `HashAlgorithmSettings` pattern. Settings gained a "MAME" section
  (path field + "Locate…"/"Clear" buttons) above the existing hash
  algorithm toggles.
- `GeneralSettingsView.swift`'s new `MAMELaunchSettings` import required
  regenerating the Xcode project (`xcodegen generate`) to register the
  new `MAMELauncher.swift` source file — this also regenerates
  `Info.plist` from `project.yml`, which silently dropped the
  `LSMultipleInstancesProhibited` key added directly to the file earlier
  this session; moved that key into `project.yml`'s own `info.properties`
  instead so it survives every future regeneration, not just this one.

### Fixed — generic "Loading DAT…" spinner, frozen 100% hashing bar, "Hashing" label with CRC32-only, and a second app instance was possible

All four reported directly by the user, one testing session:

- **Generic loading icon while a DAT loaded.** Root cause: `DATLoader
  .load(contentsOf:)` read the entire DAT file into memory with a single
  blocking `Data(contentsOf:)` call, with zero progress signal, before
  any of the existing counting/parsing progress phases even began — for
  a real full MAME driver-set DAT (hundreds of MB), and worse/less
  predictable under iCloud Drive sync (this app's own ROM folders live
  under `~/Documents`, which is iCloud-synced), that raw read alone could
  take a real, unpredictable stretch of time with nothing but a bare
  spinner and "Loading DAT…" to show for it. Fixed: `DATLoader` now reads
  the file in 4MB chunks via `FileHandle`, reporting real
  (bytesRead, totalBytes) progress — a real determinate bar during this
  phase now, same as the counting/parsing phases already had.
- **Switching between two DATs left the previous one's data fully visible
  and interactive the whole time.** Also reported directly: comparing an
  older MAME version's results by loading its DAT could take a real
  while, and the *entire previous* Games/Database view — including a
  stale "DAT: name version" header — stayed exactly as it was underneath
  the small loading card, reading as if it were still current rather than
  about to be replaced. Fixed: the whole Database/Games/detail area is
  now replaced outright by a real loading placeholder
  (`loadingDATPlaceholder`) while `isLoadingDAT` is true, and the header's
  DAT name/version line says "DAT: Loading…" instead of the old, no-
  longer-accurate one — nothing trustworthy is shown again until the new
  DAT actually finishes.
- **Hash progress bar stuck at 100% for a long time.** Hashing finishing
  doesn't mean the scan is done — comparing every hashed file against a
  large DAT (`ROMMatcher.match`) is its own real, separately-timed phase
  (measured as long as ~13 minutes on a large multi-folder MAME system
  before this session's own parallelization fix), but nothing distinguished
  it from "hashing just finished" — the last-known 100% hashing bar just
  stayed frozen on screen for however long matching then took. Fixed: a
  new, honest "Comparing against the database…" phase indicator, shown
  the moment hashing's progress is handed off to matching.
- **"Hashing" label was wrong for CRC32-only mode.** That mode's fast
  path (see the entry below) doesn't actually hash decompressed bytes at
  all — it reads a stored checksum. Simplified further per feedback: the
  progress label now always says "Calculating" instead of "Hashing",
  regardless of which algorithms are enabled — accurate for CRC32-only
  (no hashing actually happens there) and simpler than conditioning the
  word on the current algorithm selection for the other combinations,
  where "Hashing" wasn't wrong, just more specific than needed.
- **A second instance of the app could be opened.** Added
  `LSMultipleInstancesProhibited` to `Info.plist` — macOS's own
  LaunchServices now activates the existing running instance instead of
  launching a second process, with no app-side code needed. Verified:
  `open -a ROMForge` twice in a row resolves to the same PID both times.

### Performance — CRC32-only mode still fully decompressed every zip entry; now reads the zip's own stored checksum instead

- Reported directly by the user, and a sharp catch: with only CRC32
  enabled (see "choose which hash algorithms" below), a scan of
  compressed archives was still slow — their own hypothesis was that
  compression, not hashing, was the real cost. Confirmed exactly right:
  `ZipArchiveHasher` decompressed every entry's *full* content regardless
  of which algorithm(s) were enabled — `HashAlgorithms` only controlled
  whether a decompressed byte got fed into each specific hash's `update()`,
  never whether decompression itself happened. CRC32 is fast; DEFLATE
  decompression is what actually dominated.
- Fixed for the common case: a ZIP entry's CRC32 is already stored in the
  archive's own central directory record (computed once, when the archive
  was built) — when `algorithms` is CRC32-only, `ZipArchiveHasher` now
  reads that value directly (`ZIPFoundation`'s `Entry.checksum`) instead
  of decompressing anything at all. Deliberately excluded from this fast
  path: Genesis `.smd` entries, since deinterleaving needs the real bytes.
  A real, documented trade-off of this fast path: it can't attempt a
  header-stripped match (that needs to actually read the file's leading
  bytes) — only relevant when the user has already chosen CRC32-only for
  maximum speed.
- Added `ZipArchiveTests` coverage: the fast path returns the exact same
  CRC32 a full decompression+hash would have, correctly leaves
  md5/sha1/headerStripped `nil`, and correctly does *not* take the
  shortcut for a `.smd` entry. 155/155 Core tests passing.

### Performance — clicking between "Database" and "Rom files" views took up to ~4 seconds

- Reported directly by the user. Root cause: every click recomputed the
  same "which games have a file inside this folder" lookup *twice*
  (`LibraryDetailView`'s `computeGameNodes()` and
  `computeScopedStatusCounts()` each call `scoped(_:)` independently), and
  that lookup always scanned the system's *entire* audit report (hundreds
  of thousands of `AuditEntry`s on a large multi-folder MAME system),
  doing a `String.hasPrefix` path comparison per entry — real, measurable
  work, duplicated on every single click.
- Fixed by memoizing that lookup (`cachedGamesInFolder`) — recomputed once
  per actual change (selecting a different "Rom files" folder/"Database"
  category, or a fresh scan producing a new report), not once per
  `scoped(_:)` call. Halves the redundant full-DAT-scan cost on every
  click; a further, deeper pass (indexed lookups instead of a per-click
  linear scan at all) remains a worthwhile follow-up for very large
  multi-folder MAME systems specifically — noted in `TODO.md`.

### Performance — scanning a system's 2nd+ folder used only one CPU core; now uses (cores − 1)

- Reported directly by the user: with only CRC32 enabled, scanning a
  second folder (`CPS1`) on a system that already had one folder scanned
  (`NEOGEO`) against the real 42,880-machine MAME 0.288 DAT looked
  "stuck" — it wasn't (confirmed alive and actively computing via `ps`/
  `sample`), just genuinely very slow: **793.4 seconds** (13.2 minutes),
  pegging a single core the entire time.
- Two real, separate bottlenecks, both single-threaded and both hit
  *every* scan of a 2nd+ folder on a system this large (not specific to
  CRC32-only mode — that was a red herring; the cost is independent of
  which hash algorithms are enabled):
  1. `LibraryViewModel.merge()` (combines a scoped folder's fresh results
     with the system's full previous report) built a `"\(game)|\(name)"`
     string key and re-scanned the ~400k-entry merged array four separate
     times (once per status count) — millions of throwaway `String`
     allocations, almost entirely ARC retain/release overhead in an
     unoptimized Debug build. Fixed: a plain `Hashable` struct key (no
     string concatenation at all) and a single pass computing all four
     counts together.
  2. `ROMMatcher.match()`'s main loop — computing each game's candidate
     file indices (hash-index lookups, plus archive-claim filtering for
     an archive-organized scan) — ran fully sequentially over all 42,880
     games regardless of core count. Fixed: split into two phases —
     phase 1 computes every game's candidates **concurrently**, capped at
     `HashingConcurrency.workerCount` (`cores − 1`, the same policy
     hashing already used, directly addressing the user's own suggested
     formula) via `DispatchQueue.concurrentPerform`; phase 2 claims files
     against those precomputed candidates **sequentially**, in the exact
     same DAT-order priority as before (a file's "who gets it first" rule
     depends on claim order, so that part has to stay single-threaded to
     avoid two games racing for the same physical file) — but phase 2 is
     now cheap (array indexing, no string work), so keeping it sequential
     no longer matters for overall speed.
- Verified via a CLI benchmark (`romforge-cli`, temporarily extended to
  hash+match then reverted) against both real folders combined (2,366
  files) and the real DAT: **100.6 seconds**, down from 793.4s — **~7.9×
  faster**, using measured 10 available cores. Same result both before
  and after (1841 correct roms, 5 surplus files) — the parallelization
  changed nothing about *what* gets reported, only how fast.
- 153/153 Core tests still pass unchanged (existing `ROMMatcher`/
  `MAMESetLayoutPlanner` tests exercise the same per-game logic through
  the now-two-phase structure; none needed rewriting since the phases
  produce bit-identical results to the original single loop, just no
  longer computed in one pass).

### Added — "Database" shows the DAT's catalog before you ever scan a ROM folder

- Reported directly by the user: opening a system (DAT loaded, folder
  configured) showed a completely empty "Database" tree until "Scan
  Folder" was pressed at least once — even though every game's name,
  description, year, manufacturer, clone/BIOS/CHD/sample info is already
  fully known from the DAT alone, with nothing about it depending on
  having scanned any actual files.
- `LibraryViewModel.cachedDATFile`/new `preloadedGames` are now visible to
  the detail view (previously kept private) — a real DAT load already
  happens as soon as a system is opened (`startPreloadDAT`, from an
  earlier fix), it just wasn't exposed for anything to read yet.
- `GameNode` (the games-tree row) now optionally carries the raw
  `DATGame` it came from (`sourceGame`) instead of only ever deriving its
  displayed fields from a real scan's `AuditEntry` list — every column
  (description, year, manufacturer, clone-of, CHD/sample/BIOS presence)
  now falls back to the DAT's own metadata when there's no scan result
  yet. Its status icon is a neutral dashed circle (⋯) rather than any of
  the four real correct/incorrect/missing/surplus states, and "Info" shows
  "Not scanned yet" — nothing here claims a real verification never
  actually happened.
- Only applies to the "Database" categories (All games/Originals/Clones/
  Bios files/Games with CHD/Games with samples) — "Verified games" and
  "Games with bad dumps" stay honestly empty pre-scan (both reflect a real
  scan result, not anything the DAT alone can answer), and a "Rom files"
  folder still needs a real scan too (which physical file is actually *in*
  that folder isn't knowable from the DAT alone).
- No change to `AuditStatus`, `ROMMatcher`, or any persisted-report
  storage — this is purely a "what to show before a scan exists" display
  path in the App layer, so a real scan's results/behavior are completely
  unaffected.

### Fixed — a root BIOS machine's own archive (e.g. `neogeo.zip`) always showed as unrecognized "surplus" under Non-Merged mode

- Found immediately after fixing the BIOS-variant over-requirement bug
  above, while re-verifying live: `neogeo.zip`/`awbios.zip` (real,
  byte-correct BIOS dumps) still showed a "?" Unknown-game icon and counted
  as pure surplus, even though every one of their roms matched the DAT
  perfectly by hash.
- Root cause: `nonMergedGame`'s doc comment says "BIOS ancestors are
  deliberately excluded from this chain" — but the filter
  (`.filter { !$0.isBios }`) excluded *every* BIOS machine in the chain,
  including the chain's own last element. `BIOSResolver.resolveDependencies`
  always includes the requested machine itself as that last element, so
  building a root BIOS machine's *own* standalone entry (e.g. `neogeo`,
  needed under Bios merge mode "Split") filtered out the only entry the
  chain had, leaving it with zero required roms — nothing to match against,
  so a correctly-dumped `neogeo.zip` matched nothing and read as surplus.
- Fixed by only excluding BIOS *ancestors*, not the chain's own last
  element (the requested machine), in `MAMESetLayoutPlanner.nonMergedGame`.
  Added a regression test (`nonMergedIncludesRootBiosOwnRoms`, 153/153 Core
  tests). Verified live end-to-end: after invalidating the stale on-disk
  DAT cache and rescanning the real Neo-Geo folder, `neogeo.zip`/
  `awbios.zip` went from "Unknown"/surplus to fully "Correct" (26 correct,
  0 missing, 0 surplus for the whole folder — up from 24 correct with 2
  BIOS files unrecognized).
- Both this bug and the one above were only caught by the user directly
  scanning a real BIOS-dependent romset — no existing test built a fixture
  where the *requested* machine was itself the chain's own BIOS root.

### Fixed — Non-Merged mode wrongly required every BIOS variant inside each game's own archive

- Found during real-hardware manual testing (2026-07-24): a real Neo-Geo
  romset (`mame0288` DAT, `NEOGEO` folder) that scanned 100% Correct earlier
  this same testing session started reporting **every single game as
  Incomplete** — "Ghost Pilots" alone was suddenly expected to contain 45
  files, only 11 of which its own zip actually has.
- Root cause: a real MAME `-listxml` dump has every BIOS-dependent machine
  redeclare *each* of its BIOS's selectable `<biosset>` variants as its own
  `<rom bios="..." merge="...">` entries — confirmed directly against the
  real 0.288 DAT (`gpilots` alone declares all 34 of `neogeo`'s region/
  Universe-BIOS variants this way, on top of its own 11 real roms).
  `MAMESetLayoutPlanner.nonMergedGame` (used by "Un-merged" Rom merge mode —
  this app's own shipped default) walked a machine's full `<rom>` list
  without excluding `merge="..."`-tagged entries, the same rule `splitGame`
  already applied — so every dependent game ended up requiring its BIOS's
  *entire* variant set bundled inside its own archive, regardless of `Bios
  merge mode` (which is supposed to be the only thing governing that,
  independently, in `foldBiosRoms`).
- Fixed by filtering `rom.mergeName == nil` in `nonMergedGame`'s per-
  ancestor rom-gathering loop, exactly like `splitGame` already does. Added
  a regression test with this exact real-world shape (`MAMESetLayoutPlannerTests.
  nonMergedExcludesOwnMergeTaggedRoms`). Verified live end-to-end: after
  invalidating the stale on-disk DAT cache and rescanning the same real
  Neo-Geo folder, results went from 0 correct/24 incomplete to 24
  correct/0 incomplete/0 missing (2 surplus, unrelated) — matching what the
  same folder correctly reported before this regression was introduced.
- Caught by the user directly using the app with real ROMs, not by
  automated testing — 151/151 Core tests (now 152) were green throughout,
  since no existing test covered a machine redeclaring merge-tagged BIOS
  roms in its own `<rom>` list.

### Added — choose which hash algorithms (CRC32/MD5/SHA1) ROMForge computes

- New "General" tab in Settings (⌘,) with three toggles — Settings now has
  two tabs: "Systems" (existing per-system merge mode) and "General"
  (this, app-wide). At least one algorithm must stay enabled (the toggle
  for the sole remaining one is disabled rather than letting it turn
  off) — MD5 and SHA1 add real CPU cost on top of CRC32, especially
  across a large collection, so a user who only cares about CRC-level
  verification (what most DATs declare anyway) can skip the other two
  for faster scans.
- Threaded a new `HashAlgorithms` option set (Core) through the entire
  hashing pipeline: `StreamingHasher` → `FileHasher`/`ZipArchiveHasher` →
  `CollectionHasher`, down from `LibraryViewModel` reading the app-wide
  `@AppStorage`-backed preference. `FileHash.crc32/md5/sha1` are now
  `String?` (nil for whichever algorithm wasn't computed) rather than
  always-populated `String`s.
- **Correctness, not just a UI toggle**: disabling an algorithm never
  causes a false "missing" — `ROMMatcher.matchesRaw`/`matchesStripped`
  only ever compare a hash field when *both* the DAT declares it and the
  scan actually computed it; an uncomputed hash is skipped, not treated
  as a mismatch. Covered by a new test,
  `uncomputedHashDoesNotRejectAMatch`.
- **Cache invalidation, correctly scoped**: `ScanCache.lookup` now also
  checks that a cached entry already covers every algorithm currently
  requested — a file cached while only CRC32 was enabled is correctly
  treated as a miss (and rehashed) the first time MD5 or SHA1 gets
  re-enabled, rather than silently missing that algorithm forever.
  Covered by a new test, `missingAlgorithmIsAMiss`.
- `DuplicateDetector` (not yet wired into any UI) updated to fall back
  from SHA1 to MD5 to CRC32 for its grouping key, in case SHA1 was
  disabled for a given scan.
- 151/151 Core tests passing (148 + 3 new, covering selective
  computation, matcher tolerance, and cache invalidation).
### Fixed — clicking "General" in Settings did nothing

- jensyleo confirmed with a real click (not just automated testing) that
  the "General" tab didn't switch to anything — a genuine bug, not the
  automation-environment limitation the previous entry above guessed it
  might be.
- First suspected `NavigationSplitView` (used by the "Systems" tab):
  it injects its own toolbar item (a sidebar-toggle button) directly into
  the shared window's toolbar, which could plausibly conflict with
  `TabView`'s own toolbar-based tab switcher. Replaced it with a plain
  `HStack`/`List` master-detail layout that claims no toolbar space at
  all — confirmed via the Accessibility tree that the sidebar-toggle
  button was indeed gone, but the actual bug persisted regardless:
  clicking "General" still did nothing.
- Real root cause: `TabView` had no explicit `selection` binding — each
  tab relied on `TabView`'s own implicit/automatic selection tracking
  instead. Verified directly: a screenshot mid-testing showed "Systems"
  permanently highlighted/selected in the tab bar no matter what was
  clicked. Fixed by adding an explicit `@State` selection (a small
  `SettingsTab` enum) plus a matching `.tag()` on each tab — the
  standard, reliable fix for this exact known SwiftUI quirk (implicit
  `TabView` selection can get stuck, especially once more than the
  trivial single-tab case is involved).
- Verified live this time, both directions: clicked "General" from
  "Systems" via the Accessibility tree and confirmed its 3 checkboxes
  actually appeared (previously only "Systems"' content ever showed no
  matter which tab was clicked); clicked back to "Systems" and confirmed
  its own content returned correctly too.

### Changed — new default merge mode: Non-Merged / BIOS Split, plus a reset button

- jensyleo's own choice, confirmed via a screenshot of the app's Settings
  screen left configured that way: new systems now default to `.nonMerged`
  Rom merge mode (every game's archive fully self-contained — least
  likely to report something unexpectedly "missing" for want of a
  parent/BIOS archive, at the cost of more disk space) and `.split` Bios
  merge mode (BIOS keeps its own separate archive, unchanged). Both
  centralized as `RomSystem.defaultMergeMode`/`defaultBiosMergeMode`, a
  single source of truth reused by `RomSystem.init`'s own defaults,
  `AddSystemSheet`'s initial picker selection, and the new reset button
  below — so the three can never drift out of sync with each other.
  Legacy decode fallbacks (for systems saved before these settings
  existed at all) deliberately still default to `.split`/`.split`,
  preserving what those old systems' *actual* historical behavior was —
  only brand-new systems get the new default.
- Added a "Restore Default Settings" button to the Settings (⌘,) merge
  mode form — resets a system's Rom/Bios merge mode back to the above
  defaults in one click, verified live via the Accessibility tree.

### Changed — BIOS merge mode is now a real 3-way setting (Merged/Split/Un-merged), not a boolean

- jensyleo provided a screenshot of a real MAME frontend's own Settings
  dialog: "Rom merge mode" and "Bios merge mode" are presented as two
  completely independent radio groups, each with the *same*
  Merged/Split/Un-merged choice — confirming the earlier "Include BIOS"
  toggle (a plain boolean whose meaning shifted depending on merge mode)
  was the wrong model entirely, not just imperfectly worded. Rebuilt to
  match:
  - `RomSystem.includeBios: Bool` → `biosMergeMode: SetMergeMode`, mirroring
    `mergeMode`'s own type — reusing `SetMergeMode` rather than adding a
    parallel enum, since the three cases and their names are identical.
  - `MAMESetLayoutPlanner` refactored so ROM-family merge logic
    (`splitGame`/`mergedGame`/`nonMergedGame`) and BIOS-fold logic
    (`foldBiosRoms`, new) are fully decoupled — previously
    `nonMergedGame` bundled BIOS-ancestor resolution into the same walk
    as parent/clone resolution, silently coupling the two axes together
    for that one mode. `foldBiosRoms` alone now decides, per
    `biosMergeMode`: `.split` → no folding, BIOS keeps its own archive;
    `.merged` → folded only into a ROM-family root (not clones directly),
    and the BIOS's own top-level entry is dropped; `.nonMerged` → folded
    into every dependent (root and clone alike), with the BIOS's own
    entry still present alongside that duplication.
  - `DATLoader`'s games-list filter now excludes the BIOS's own entry
    only under `biosMergeMode == .merged` (previously gated by the old
    boolean directly).
  - Verified directly against the real 50,097-machine test DAT via
    `romforge-cli` (now accepts a `bios:split|merged|nonmerged` argument
    too): `bios:merged` produces exactly 80 fewer top-level games than
    `bios:split`/`bios:nonmerged` (42800 vs. 42880) — the real count of
    BIOS machines in that DAT, confirming only the BIOS's own entries
    were dropped, nothing else.
  - `AddSystemSheet`/`SystemSettingsView` UI rebuilt to match the
    reference screenshot's own layout and wording as closely as SwiftUI
    allows: two `GroupBox`es ("Rom merge mode"/"Bios merge mode"), each a
    native macOS radio group with labels like "Merged (BIOS in parent)" /
    "Split (BIOS in separate file)" / "Un-merged (BIOS in parent and
    clones)". Verified live via the Accessibility tree (screenshots kept
    catching unrelated windows on this
    machine, entirely by coincidence of shared screen regions — deleted
    each without reading further) that both radio groups render with the
    correct 3 options each, and that their selection state correctly
    reflects a real saved system's data (including through the legacy
    boolean → three-way migration).
  - A system saved under the earlier (same-day) boolean design still
    loads: the old `showBiosSeparately` JSON key is read as a fallback,
    mapped `true` → `.split`, `false` → `.merged`.
  - 148/148 Core tests passing, including a rewritten
    `biosMergeModeIsIndependentOfRomMergeMode` covering all three
    `biosMergeMode` values against a fixed `mergeMode`.

### Added — "Database"/"Rom files" tree collapse state now persists

- Collapsing either section in the sidebar tree (via their chevron
  header buttons) reset back to expanded on every relaunch —
  `isDatabaseSectionExpanded`/`isRomFilesSectionExpanded` were plain
  `@State`, scoped to the current session only. Switched both to
  `@AppStorage`, the same persistence `TableColumnCustomization` already
  uses elsewhere, just for a plain `Bool` instead of an encoded struct.
- Verified live: pressed the section header's actual button via the
  Accessibility tree (`AXPress`, found by walking `entire contents` down
  to the specific `AXButton` — a coordinate click intermittently landed
  on a different app's window, since several open apps' windows happen
  to share this machine's exact screen frame), confirmed the row count
  dropped from 13 to 5 (collapsing "Database"'s 8 category rows), then
  confirmed across two independent clean-quit/relaunch cycles that it
  stayed collapsed, and a third cycle confirming re-expanding it also
  persists.

### Fixed — Merged mode wrongly expected a separate archive per clone

- Per RomVault's own merge-type reference
  (wiki.romvault.com/doku.php?id=merge_types): under `.merged`, a clone
  has **no archive of its own at all** — everything is combined into the
  parent's single archive (e.g. `puckman.zip`). `DATLoader.datFile` still
  listed every clone as its own top-level game/archive to scan, exactly
  like `.split`/`.nonMerged` (which correctly *do* keep one archive per
  clone) — meaning ROMForge would permanently report every clone archive
  as "missing" under Merged mode, since a real Merged collection never
  has that file. Verified directly against the real 50,097-machine test
  DAT: Merged now correctly produces 15,205 top-level games (parents +
  BIOS only) instead of the same 42,880 as Split/Non-Merged.
  `MAMESetLayoutPlanner.mergedGame` itself already correctly folded each
  clone's roms into its parent's entry — only the top-level games-list
  filter was missing the exclusion. Covered by a new test,
  `mergedModeExcludesClonesFromGamesList`.
- Flagged by jensyleo as still needing a broader, calmer review of the
  whole merge-mode/BIOS rom-derivation logic beyond this specific fix —
  tracked in `TODO.md`.

### Fixed — internal panel divider sizes now genuinely persist (verified live)

Three real, distinct bugs stacked on top of each other across this
investigation — each one masked the next until fixed in turn. Verified
this time with an actual mouse drag (`cliclick`, installed via Homebrew
for this), reading real divider positions via the Accessibility
(`System Events`) tree rather than screenshots, across two independent
clean-quit (real ⌘Q/Quit-menu)/relaunch cycles that both reproduced the
dragged layout exactly.

1. **Competing Auto Layout constraints.** `AutosavingSplitView`'s first
   version added a plain `greaterThanOrEqualToConstant` width/height
   constraint per pane for minimum sizes — this fights `NSSplitView`'s
   own internal Auto-Layout management of its arranged subviews, and
   every SwiftUI-driven re-render (scan progress, log lines, table
   selection — all frequent) could re-trigger a layout pass where the
   competing constraint won. Fixed by moving minimum-size enforcement to
   `NSSplitViewDelegate`'s `constrainMinCoordinate`/`constrainMaxCoordinate`
   (the idiomatic, non-conflicting mechanism) and setting
   `translatesAutoresizingMaskIntoConstraints = true` on each hosting view.
2. **`NSSplitView.autosaveName` itself turned out unreliable in this
   context.** Even after fix #1, a live drag's saved frame was not being
   restored on relaunch. Direct inspection of the saved
   `UserDefaults` data caught it red-handed: a *previous* test session
   had left a genuinely corrupted frame on disk (two edge panes at
   exactly zero width) — `autosaveName`'s restore is unconditional, so
   it faithfully kept re-applying that corrupted frame forever,
   regardless of fix #1. Replaced `autosaveName` entirely with hand-rolled
   persistence: each `AutosavingSplitView` now saves/restores **fractions
   of its own total length** to a plain `UserDefaults` key, applied only
   once its `NSSplitView` has a real, non-trivial frame (checked
   idempotently from `updateNSView`, not guessed via a fixed delay).
3. **`NSSplitView`'s own default initial layout is non-deterministic in
   this specific SwiftUI-hosted setup.** With *nothing* saved and *no*
   drag involved, three consecutive fresh launches were compared
   side-by-side: two produced a sane, minimum-respecting layout and one
   collapsed both edge panes to zero width anyway — the same corruption
   as #2, but reproducible from a clean slate, proving it wasn't only a
   leftover-bad-data problem. `NSSplitView` apparently never guarantees a
   sane default arrangement for frame-based arranged subviews with no
   explicit initial position. Fixed by never letting that ambiguous
   default apply at all: an explicit position is now set for every
   divider on first real layout, always — restored fractions if any are
   saved, otherwise an even split.
- `TODO.md`'s "not yet conclusively verified" note is resolved.

### Fixed — DAT loading could hang for a very long time on a real full MAME driver set (O(n²))

- Reported as "it got stuck loading the DAT" — genuinely wasn't
  stuck, just catastrophically slow: `MAMEDataset.machine(named:)` did a
  **linear scan of every machine** on each call, and
  `MAMESetLayoutPlanner.buildGame` calls it (directly, or via
  `BIOSResolver`/device-ref resolution) *once per machine* while
  `DATLoader.datFile` converts the whole dataset. For a real full MAME
  driver set (this session's test DAT: 50,097 machines), that's an
  O(n²) pass — tens of billions of comparisons — indistinguishable from
  a genuine hang in an unoptimized Debug build. `MAMESetLayoutPlanner
  .mergedGame`'s own clone lookup (`dataset.machines.filter { $0.cloneOf
  == machineName }`) had the identical problem.
- Fixed by having `MAMEDataset` build `[String: MAMEMachine]` and
  `[String: [MAMEMachine]]` (by parent) indices once at `init`, turning
  every lookup into O(1); `Equatable` is now hand-written to compare
  only `machines` itself, not the derived indices. Measured directly
  against the same 50,097-machine test DAT via `romforge-cli` (now
  accepts an optional merge-mode argument and prints load time): **all
  three merge modes now load in ~10 seconds** (previously would have
  taken minutes to hours) — confirmed for Split, Merged, and
  Non-Merged.
- This was a pre-existing Core bug, not something introduced by this
  session's other changes — it simply hadn't been exercised against a
  real, full-size MAME DAT (50,000+ machines) until now.

### Fixed — internal panel sizes (Database/Games/Roms/Log) now persist too

- Reported right after the main window's own frame-persistence fix: the
  window itself remembered its size, but the panel dividers *inside*
  it (Database/Games/Roms on top, Detail/Log below) reset every
  relaunch. Root cause: SwiftUI's `VSplitView`/`HSplitView` give a
  draggable divider for free but expose no persistence API at all —
  unlike the outer window frame, which SwiftUI happens to restore on
  its own via an internal, `WindowGroup`-content-type-keyed mechanism
  that doesn't extend to split views nested inside the content.
  - Added `AutosavingSplitView` (`App/Sources/AutosavingSplitView.swift`)
    — a small `NSSplitView`-backed `NSViewRepresentable` replacement for
    both, using `NSSplitView.autosaveName` directly (the same kind of
    real AppKit persistence mechanism already verified, for the main
    window's own frame, to survive quit/relaunch reliably).
  - Replaced the nested `VSplitView { HSplitView { ... } HSplitView {
    ... } }` in `LibraryDetailView` with three named
    `AutosavingSplitView`s (`ROMForge.mainRowsSplit`,
    `ROMForge.databaseGamesRomsSplit`, `ROMForge.detailLogSplit`), each
    remembering its own divider position independently.

### Fixed — "Include BIOS" is now fully independent of merge mode

- Two rounds of misreading RomVault's own merge-type reference
  (wiki.romvault.com/doku.php?id=merge_types), corrected in sequence:
  the first pass wrongly claimed the BIOS always gets its own separate
  archive regardless of merge mode; a second pass corrected that for
  Non-Merged specifically, but still kept the BIOS option conceptually
  *tied to and gated by* merge mode (disabled/forced depending on which
  mode was selected). Given the actual wiki definitions quoted directly:
  Split/Merged/Non-Merged describe **only** how a clone's roms relate to
  its parent archive — none of the three mentions BIOS handling as part
  of what defines them. BIOS inclusion is a genuinely separate,
  independent axis.
  - Renamed the setting (and the underlying `RomSystem`/`DATLoader`
    property, `showBiosSeparately`/`includeBiosAsOwnGame` →
    `includeBios`) and its UI to a plain **"Include BIOS"** toggle,
    always enabled regardless of merge mode — no more forced/disabled
    states tied to the Split/Merged/Non-Merged picker. Existing saved
    systems still load correctly (the JSON key is kept as
    `showBiosSeparately` for backward compatibility; only the in-memory
    Swift property name changed).
  - Rewrote the merge-mode help text in the Add System sheet and
    Settings to match the wiki's actual wording — no BIOS mentions in
    the Split/Merged descriptions, since the reference itself doesn't
    make any.
  - `MAMESetLayoutPlanner`'s actual rom-layout logic needed no change —
    it was already correct (Split/Merged exclude BIOS roms from every
    game's own archive; Non-Merged duplicates them in) — only the
    App-layer setting's framing/coupling to merge mode was wrong.

### Added — a real Settings (⌘,) window for per-system merge mode / BIOS setting

- Merge mode and "show BIOS as its own separate entry" were only ever
  set once, in the Add System sheet, with no way back into them for a
  system created before this existed. A first pass put this behind a
  sidebar right-click ("Edit Merge Settings…") — moved instead to a
  proper macOS Settings window (⌘,, `SystemSettingsView`, added via
  SwiftUI's `Settings { }` scene), the conventional place a user
  actually looks for this kind of configuration. Lists every configured
  system on the left; picking one shows its merge mode / BIOS toggle on
  the right, auto-saved on change like every other macOS Settings pane
  (no separate Save button) via the existing `SystemLibraryStore.update`.
  Changing either setting invalidates the cached DAT (both the
  in-memory and on-disk caches key on them), so the next open/scan
  re-parses under the new settings. Required hoisting `SystemLibraryStore`
  from `ContentView` up to `ROMForgeApp` itself, since the Settings
  window is a sibling `Scene`, not a child of `ContentView`.

### Fixed — window size/position not actually being remembered

- The previous fix for this (below) added `.onAppear { ... }` directly
  onto `ContentView()` at the `WindowGroup` call site to try an
  AppKit-level `NSWindow.setFrameAutosaveName` workaround. That never
  actually took effect — traced by direct testing (`NSLog` + manual
  resize/quit/relaunch cycles) to SwiftUI itself already restoring this
  window's frame automatically, with no extra code needed at all, keyed
  off the *exact static type* of `WindowGroup`'s content. Attaching that
  `.onAppear` changed the content's type from `ContentView` to
  `ModifiedContent<ContentView, _AppearanceActionModifier>`, which
  silently orphaned whatever frame had been saved under the original,
  unmodified key — the direct cause of "it doesn't remember the window
  size" being reported. Fixed by reverting to a bare
  `ContentView(store: store)` in `WindowGroup` with zero modifiers
  attached at that call site, letting SwiftUI's own (now verified
  working) restoration do its job undisturbed.
- Column widths/order/visibility for both tables were never actually
  affected by this bug — they persist through a separate, explicit
  `TableColumnCustomization` + `UserDefaults` mechanism (unrelated to
  window-frame restoration) that was already working correctly.
- Added a "Reset Column Sizes" item to the app's View menu — clears both
  tables' saved column customization back to their defaults, in case a
  bad layout needs undoing.

### Fixed — "Counting machines…" now shows real progress

- The up-front byte-count pass `MAMEListXMLParser` does to learn a
  total (before the real parse, which is what the determinate bar
  further down actually uses) had no progress of its own — for a real
  full-driver-set MAME DAT (hundreds of MB) it can take a few real
  seconds, and until now that showed as a bare spinner indistinguishable
  from a stall. It now reports (bytes scanned, total bytes) every ~8MB,
  giving this phase its own real determinate bar too.

### Fixed — DAT no longer re-parses from scratch on every app launch

- Reopening the app on a previously-configured system re-parsed its DAT
  file from zero every time, even when nothing about it had changed —
  `LibraryViewModel`'s DAT cache only ever lived in memory, so a fresh
  process (every app launch) always started with an empty cache. For a
  large MAME `-listxml` dump this could cost the better part of a minute
  on every single launch, not just the first.
- Added `DATFileCache` (Core) and `DATCacheLocation` (App) — a small
  disk-persisted cache alongside the existing `ScanCache`/
  `AuditReportDatabase`, keyed by the DAT file's own (size, modification
  date) plus the merge mode/BIOS-display settings it was parsed under.
  `LibraryViewModel.preloadDAT`/`scan` now check this cache before
  parsing and only fall back to a real parse when the source file
  changed or the settings differ from what's cached — this also fixes
  the reported "closing and reopening the app re-loads the DAT" problem,
  since the disk cache survives across process restarts where the old
  in-memory one couldn't.
- `DATHeader`, `DATRom`, `DATDisk`, `DATGame`, `DATFile`, and
  `RomDumpStatus` gained `Codable` conformance to support this.
- Removing a system now also deletes its DAT disk cache file, alongside
  its existing scan cache/audit-database cleanup.
- **Note**: renaming `includeBiosAsOwnGame` → `includeBios` later in this
  same unreleased batch (see "Include BIOS" entry below) changed this
  cache's JSON key, which silently invalidates any cache file written by
  a build from before that rename — a one-time re-parse next launch,
  not a recurrence of the bug above. Confirmed by inspecting an existing
  cache file directly: it still had the old key name and a stale
  `mergeMode` from before a since-changed system setting, both of which
  correctly forced exactly one fresh parse. It won't happen again once
  a build with the new key has written a fresh cache once.

### Added — configurable MAME merge mode (Split/Merged/Non-Merged) + BIOS display

- `MAMESetLayoutPlanner`'s three merge modes already existed in Core but
  were hardcoded to `.split` at the `DATLoader` call site, with a doc
  comment explicitly noting "ROMForge has no per-system merge-mode
  setting yet". Now genuinely configurable: `DATLoader.load` takes a
  `mergeMode: SetMergeMode` parameter (default `.split`, preserving
  exact prior behavior), and the Add System sheet has a segmented picker
  (Split/Merged/Non-Merged) with mode-specific help text, stored per
  system (`RomSystem.mergeMode`, backward-compatible `Codable` default
  for systems saved before this existed).
- Added a second, related setting: whether a BIOS machine (e.g.
  `neogeo`) gets its own top-level game entry (`RomSystem
  .showBiosSeparately`, default `true`). Researched first, not
  guessed: every real MAME/RomVault/ClrMamePro tool always keeps the
  BIOS as its own set across all three standard modes — what changes
  between modes is only whether its *content* gets duplicated into
  dependent games (Non-Merged only), never whether it has an entry at
  all. So hiding the BIOS's own row is a ROMForge-specific display
  choice, not a standard convention, and is only actually correct under
  Non-Merged (the one mode where a dependent game's own expected roms
  already include the BIOS's) — the toggle is disabled/forced on
  otherwise, with help text explaining why, rather than silently
  producing an audit with the BIOS's roms unaccounted for anywhere.
- 2 new `DATLoader` tests confirming both settings actually change the
  produced `DATFile` (147 tests total).
- **Known gap, tracked in TODO.md**: only settable when adding a system;
  there's no edit flow for an existing one yet.

### Changed — an extra file inside an otherwise-matched game now shows yellow, not green

- Following the "dino.zip shown twice" fix below, a game with a surplus
  entry folded into its own row still showed green (Correct) — silently
  the same as a perfectly clean set. `aggregateStatus(for:)` (the Games
  tree's own icon/color logic, deliberately distinct from the shared
  Core `AuditStatus.worst(among:)`, which treats correct/surplus as
  equally low severity at the entry level) now treats any surplus entry
  the same as incorrect: yellow. "Info" says "Extra file in archive"
  instead of the previous "Ok (extra file in archive)", matching the
  now-yellow icon rather than leading with "Ok".

### Fixed — a matched game could also show as a second, separate "Unknown" row

- Found via a real scan: "dino.zip" appeared twice — once correctly
  matched as "Cadillacs and Dinosaurs (World 930201)", and again as its
  own "Unknown game" row, same filename, gray "?" icon. Root cause: an
  extra file inside `dino.zip` that the DAT doesn't call for (a real
  stray/leftover rom, not a scan bug) was correctly classified
  `.surplus`, but `computeGameNodes` grouped every surplus entry into
  its own row keyed by containing-archive filename with no regard for
  whether that archive already belonged to a real matched game —
  reading as if the same archive had been detected twice.
- Fixed by folding a surplus entry into its *own* game's row when the
  archive it lives in is named after a real matched game, instead of a
  separate phantom node — selecting that game now shows the extra file
  right there in its own Roms list (still flagged `.surplus`/gray "?"),
  and its "Info" column says "Ok (extra file in archive)" rather than a
  bare "Ok" that would otherwise hide the extra content. A surplus file
  in a *genuinely* unrecognized archive still gets its own "Unknown
  game" row, unchanged.

### Added — cancel button for DAT loading/hashing, with a consequence alert

- Both long-running phases (DAT loading and folder-scan/hashing) can now
  be cancelled mid-flight via a "Cancel" button on the progress overlay.
  Real cancellation, not just hiding the UI: `MAMEListXMLParser`,
  `FolderScanner`, `FileHasher`, and `CollectionHasher` now check
  `Task.isCancelled`/`Task.checkCancellation()` cooperatively at several
  points (every ~100 machines while parsing, every ~200 files while
  walking, every file while hashing) — previously nothing in that chain
  ever looked at cancellation, so a cancelled `Task` would have kept
  running to completion regardless.
- Real bug caught while wiring this in: `LibraryViewModel.scan()`/
  `preloadDAT()` run their work inside a `Task.detached` (to get off the
  main actor) — a *detached* task is unstructured, so cancelling the
  wrapper `Task` that awaits it does **not** propagate cancellation to
  it. Fixed by keeping a direct handle to the detached task itself and
  cancelling that explicitly.
- On cancel, an alert explains the concrete consequence rather than
  leaving the user to wonder why the report looks empty/incomplete:
  cancelling DAT loading means nothing can be scanned yet; cancelling
  mid-hash means the report is now stale for whatever wasn't reached
  (shows as missing even if actually present).

### Changed — hashing leaves one CPU core free

- `FileHasher`/`CollectionHasher` sized their concurrent worker pool to
  every available core (`ProcessInfo.processInfo.activeProcessorCount`),
  which could make the rest of the Mac (including ROMForge's own UI
  thread) noticeably sluggish during a big scan. New shared
  `HashingConcurrency.workerCount(for:)` caps it to core count − 1
  instead — a deliberate trade of a little raw hashing throughput for a
  machine that stays responsive while a scan runs in the background.

### Fixed — "Add System" was collapsing into the toolbar's "»" overflow menu

- With no explicit placement, "Add System" competed for the same space
  as the detail view's Scan/Fix/Export buttons and was the one macOS
  chose to hide once the window got narrower — hardly "add a system",
  the app's most basic action. Moved to `.navigation` placement (its own
  group, next to the sidebar toggle) with a visible text label
  (`.titleAndIcon`), so it can't be collapsed into the overflow menu and
  no longer reads as a bare, unlabeled "+".

### Fixed — the "Loading DAT" bar still started as a bare, unexplained spinner

- Root cause found: `LogiqxDATParser` doesn't fail fast on a wrong-format
  document — for a MAME `-listxml` dump (root `<mame>`, not
  `<datafile>`), it kept parsing the *entire* ~320MB document (its
  `<machine>` elements masquerading as valid Logiqx entries, since this
  parser accepts either tag name) before finally failing only at the
  very end on a missing root check. `DATLoader` always tries this parser
  first, so every single MAME scan silently burned through a full parse-
  and-discard pass before ever reaching the parser that actually handles
  it — with zero progress reporting the whole time.
- Fixed by aborting `LogiqxDATParser`'s `XMLParser` the moment the
  document's very first element isn't `<datafile>`, reported as a clean
  `DATParsingError.missingRootElement` rather than a generic XML error.
  A wrong-format DAT now fails near-instantly instead of after a full,
  wasted parse.
- The much smaller remaining gap — `MAMEListXMLParser`'s own up-front
  byte-count pass (needed to learn a total before it can show a
  determinate bar) still takes a few seconds with no bar of its own —
  now labeled "Counting machines…" instead of the same generic "Loading
  DAT…", so it reads as a distinct, brief phase rather than an
  unexplained stall.

### Added — DAT loads immediately on selecting a system, not tied to scanning

- Loading the DAT previously only ever happened as the first phase of a
  real Scan — selecting/adding a system with its DAT and folders already
  configured did nothing on its own until "Scan Folder" was pressed.
  `LibraryViewModel.preloadDAT(system:)` now runs as soon as a system's
  detail view appears (a no-op if that exact DAT is already cached), so
  by the time the user presses Scan, the DAT is very often already
  loaded and cached.

### Added — every readily-available DAT field is now a (hideable) column

- Following a full inventory of the DAT/MAME parsing model, every field
  that was already parsed but never reached the UI is now available as
  a column (all new ones default to hidden — "Edit Columns…" turns them
  on):
  - **Games table:** Clone of, CHD (disk name), Samples, BIOS, Year,
    Manufacturer, Required BIOS (a machine's own selectable BIOS
    variants), Device refs.
  - **Roms table:** MD5, Dump status (spells out `baddump`/`nodump`
    separately, where "Info" only ever said "(bad dump in DAT)" for
    both), Merge name (the `merge=` parent-archive rom this one is
    shared with).
- `DATGame` gained `year`/`manufacturer`/`biosSetNames`/`deviceRefs` —
  parsed by `MAMEListXMLParser` and previously discarded when converting
  a `MAMEMachine` into a `DATGame` in `DATLoader`. `AuditEntry` gained
  matching fields plus `romDumpStatus`/`mergeName`/`chdNames`, persisted
  in the audit database (schema bumped to version 3).
- Fields MAME's `-listxml` exposes but the parser doesn't read *at all*
  yet (driver status, control type, display specs, chip list, software
  list refs) are documented in DEVELOPER-NOTES.txt as future work — a bigger
  change (new parser elements, not just new columns).

### Fixed — "Rom files" folders no longer inherit "Database"'s status filter

### Added — DAT is parsed once per system, not on every single Scan

- Every Scan re-parsed the DAT from scratch, even for the exact same
  system it was already parsed for moments ago — for a real MAME DAT
  that's over a minute of pure XML parsing wasted on every rescan, when
  the DAT itself essentially never changes between one scan and the
  next of the same system.
- `LibraryViewModel` now caches the last successfully parsed `DATFile`
  keyed by its `datURL` — a scan of the same system with the same DAT
  reuses it and skips "Loading DAT" entirely (logged as "Using
  already-loaded DAT — scanning folders…"); only actually reparses when
  `system.datURL` changes (a different system, or the same system
  pointed at a new DAT file).

### Fixed — "Loading DAT" bar didn't appear until the first 100 machines parsed

- The determinate progress bar only started showing once the first
  throttled callback fired (every 100 machines) — for however long that
  took, the overlay showed a bare spinner with no bar, then the bar
  suddenly popped in. Now reports "0 of total" immediately once the
  total is known, so the bar is there from the very first frame.

### Changed — swapped "Game name"/"File name" column order in the Games table

### Changed — Games table is flat, no more parent/clone tree; added "Game name" column

- A clone game (e.g. `sf2.zip`'s clone set) used to nest under its parent
  in a disclosure tree — a clone is still its own separate archive file
  on disk, so hiding it behind an expansion arrow made it easy to miss
  entirely. Every game/archive is now its own flat row.
- "Game name" originally (wrongly) showed the DAT's short internal
  machine code (e.g. "sf2") — nearly identical to the archive's own
  filename minus its extension, so the column added no real
  information. Fixed to show the DAT's actual `<description>` instead
  (e.g. "Street Fighter II: The World Warrior (World 910522)") — a new
  `AuditEntry.gameDescription` field threads this through from
  `DATGame.description`, persisted in the audit database (schema
  version bumped to 2, with a migration adding the column to existing
  databases). Column order: File name, Game name, Info, Expected file
  name.
  - **Note:** a system's *previously* persisted scan predates this
    field, so its cached report shows the short code as a fallback
    until scanned again — re-running Scan populates the real
    description going forward.

### Changed — status filter is a real multi-select, not one-at-a-time

- Correct/Incorrect/Missing/Surplus used to be mutually exclusive — only
  one status (or none) could ever be shown at once, so "Correct and
  Incorrect together, Missing hidden" — exactly what a folder-level
  audit needs — wasn't expressible at all. Each status is now an
  independent on/off toggle; click any combination on or off freely.
- Still tracked as two independent sets so "Database" and "Rom files"
  keep their own starting point: `databaseStatusFilters` defaults to
  just Correct ("is my collection good?"), `romFolderStatusFilters`
  defaults to all four ("what's really in this folder?", so nothing a
  folder actually contains is hidden by default). Switching between a
  Database category and a Rom folder keeps each side's own choices
  instead of one bleeding into the other. "Clear filter" is now
  "Show all", turning every status back on.
- Also removed the DAT/folder path list shown under the "DAT: MAME"
  header (redundant with the "Rom files" tree itself).

### Fixed — a "Rom files" folder's Missing filter no longer floods in the whole DAT

- Missing roms have no local path, so the folder-scoping filter used to
  keep them regardless of which folder was selected — meaning turning on
  "Missing" while browsing any one folder showed the DAT's *entire*
  missing list (tens of thousands of entries from completely unrelated
  systems), which drowned out combining Correct+Incorrect+Missing into
  anything actually useful for that folder.
- Now scoped to games that already have at least one real file *in that
  folder* — i.e. incomplete sets the folder is genuinely part of —
  rather than every missing rom in the whole collection.

### Fixed — status button counts didn't change no matter where you clicked

- Correct/Incorrect/Missing/Surplus's numbers came straight from the
  DAT-wide `AuditReport` totals — clicking a "Rom files" folder or a
  "Database" category changed what the table showed, but the counts
  next to each button stayed frozen at the whole-collection numbers,
  which looked broken next to a table now showing a tiny fraction of
  that count.
- Both now share the same category/folder scoping logic
  (`LibraryDetailView.scoped(_:)`) — the counts reflect exactly what's
  in the current scope, for every status, regardless of which status
  toggles happen to be on.

### Changed — status counts are per-archive (ZIP/7z), not per individual ROM

- Correct/Incorrect/Missing/Surplus counted individual ROM entries — a
  single archive routinely holds dozens of them, so a folder with a
  couple dozen ZIPs showed a count in the thousands (e.g. "NEOGEO"
  reporting "3028"), which didn't correspond to anything visible or
  reasoned-about on screen.
- Now counts distinct games/archives instead, using the same
  worst-status aggregation already shown by each row's icon in the
  Games tree — one archive, one count, consistent with what "Games (N)"
  above the table already means. Verified: selecting "NEOGEO" now shows
  "Correct: 26", matching its "Games (26)" header exactly.

### Fixed — resizable panels and a misleading blank "File name" cell

- The Database/Games/Roms row and the Detail/Log row weren't wrapped in
  their own `VSplitView`, and "Database"/"Log" both had a `maxWidth` cap
  that boxed them in almost immediately — every panel divider is now
  freely draggable, including the one between the top and bottom rows.
- The roms table's "File name" column showed a bare empty cell for any
  `.missing` rom (there's no local file, so no path to take a name
  from) — correct, but visually indistinguishable from a rendering bug.
  It now shows a "— not found —" placeholder in secondary color instead,
  while "Rom name" still carries the DAT's expected name.

### Fixed — real false-negative matching bugs, found testing against a real MAME 0.288 DAT and a real Neo-Geo romset

- **Cross-machine ROM "theft" in large DATs** (`ROMMatcher`): matching
  pooled every scanned file into one flat, DAT-wide candidate pool with
  first-match-wins. In a 42,880-game MAME DAT, several *unrelated* machines
  independently declare the same shared hardware ROM as their own
  (non-`merge=`) rom — e.g. `kf2k3pcb`, `ms5pcb`, `neogeo`, and `svcpcb` all
  declare `sfix.sfix`. A machine the user doesn't even own (no archive for
  it in the scan) could still "steal" a real file belonging to one they do,
  simply by coming first in DAT order — reporting the real one "missing"
  even with a perfect dump. Fixed by scoping each game's candidates to its
  own same-named archive when the scan is zip-organized (no cross-archive
  fallback); a loose-file scan keeps the original unrestricted pooling,
  since there's no archive identity to scope by.
- **Duplicate rom declarations within one machine** (`MAMESetLayoutPlanner`):
  some real `-listxml` dumps redeclare the exact same rom (identical name +
  hash) more than once under one machine (e.g. `neogeo`'s `sm1.sm1`) — left
  as two logical requirements for one physical file, one slot could never
  resolve to "correct" even with a complete dump. Now deduplicated.
- Verified against a real MAME 0.288 DAT (50,097 machines, 42,880 after
  filtering internal device machines) and a real 25-zip Neo-Geo romset:
  before the fix, 130 correct / 178 incorrect / 188,232 missing; after,
  308 correct (100% of the physical files present) / 0 incorrect / 187,760
  missing (all legitimately-absent games) / 0 surplus.
- Corrected `DEVELOPER-NOTES.txt`'s region/language checklist item, which read as
  verified in general but was only ever tested against No-Intro/TOSEC DATs
  — MAME `-listxml` DATs have no structured or naming-convention-based
  region/language data at all, so showing nothing there is correct
  behavior, not a bug.

### Added — real per-phase progress and timing during a scan

- A scan previously showed one indeterminate "Scanning folders…" spinner
  for its *entire* duration, no matter which of four very different
  phases was actually running — for a large MAME DAT the biggest single
  phase turned out to be parsing the DAT's XML itself (over two minutes
  for a ~320MB DAT in an unoptimized build), which the old message
  actively mislabeled as folder scanning.
- The overlay and log now distinguish, in order: **Loading DAT…** →
  **Scanning folders… (live file count)** → **Reading archive N of
  M…** (each zip's central directory, read sequentially before any
  hashing starts) → **Hashing N of M files…** (the pre-existing
  determinate bar). Every transition is logged with that phase's actual
  duration, so the log panel reads as a real timeline instead of just a
  start line and an end line.
- Fixed a real bug found while verifying this: the "Found N files —
  hashing…" log line was being appended *after* the entire scan
  (including hashing) had already finished, since it lived outside the
  `Task.detached` block instead of firing at the moment the folder walk
  itself completed — so it always reported a stale, meaningless
  timestamp.
- Verified against the same real MAME/CPS1/Neo-Geo collection used to
  verify scoped scanning: log line `[15:41:20] Scanning mame0288 (2
  folders)…` → `[15:44:02] Loaded DAT in 161.7s — scanning folders…` →
  `[15:44:02] Found 112 files on disk in 0.0s — reading archive
  listings…` → `[15:48:59] Done in 458.8s: 1226 correct, 3 incorrect,
  186839 missing, 1137 surplus.` — same result as every prior run, DAT
  parsing alone accounting for over a third of total scan time.

### Added — scan a single ROM folder without rescanning everything else

- The toolbar "Scan" button is now context-aware: with a "Rom files"
  folder selected, it reads "Scan Folder" and only re-derives *that*
  folder from disk; with a "Database" category selected (or nothing
  folder-specific), it stays "Scan" and scans every configured folder,
  same as before.
- A folder-scoped scan's result is *merged* into the existing report
  (`LibraryViewModel.merge`) rather than replacing it — a "missing"
  verdict from a scan that only looked at one folder means "not in this
  folder", not "not found anywhere", so it falls back to the previous
  report's verdict for that exact (game, rom) pair when that was already
  a real match. Otherwise, adding a second ROM folder and scanning it
  would have wrongly flipped every game found only in the *first* folder
  back to "missing".
- Verified against real data: scanned a 25-zip Neo-Geo folder, then added
  and scanned an 86-zip Capcom CPS1 folder (2,058 individual roms) —
  merged report showed 1,226 correct (308 Neo-Geo + 918 CPS1), and the
  Neo-Geo games (`neogeo`, `mslug`, `wh2`, ...) stayed "correct" even
  though the second scan never looked at their folder again.

### Changed — distinct icons per "Database" category (placeholder SF Symbols)

- Every "Database" category shared the exact same `tablecells` icon,
  giving no visual distinction at a glance. Each now has its own SF
  Symbol (`DatabaseFilter.symbolName`). These are still placeholders, not
  real custom icon designs — tracked as a new pending item in
  `DEVELOPER-NOTES.txt` for whenever there's time for an icon design pass, same as
  the app's own icon went through earlier.

### Added — add more ROM folders to an existing system, not just at creation

- `SystemLibraryStore.update(_:)` (new) persists an in-place edit to an
  already-configured system, matched by id. `LibraryDetailView` gained an
  "Add Folder…" leaf under "Rom files" (opens the same multi-select
  `NSOpenPanel` `AddSystemSheet` uses) — previously a system's ROM
  folders could only ever be set once, at creation time; there was no way
  to add another folder to a system already in the sidebar without
  removing and recreating it (losing its scan history). `ContentView`
  wires the new folder list back through `store.update`. A Scan still
  has to be run again to actually audit a newly added folder's contents.

### Added — clicking a "Rom files" folder scopes the same audit tree, not a separate raw view

- Clicking a folder under "Rom files" briefly showed an independent raw
  `FolderScanner` disk listing (name/size/path, no status colors). Per
  explicit follow-up feedback, replaced with the *same* audit-driven
  Games tree "Database" categories use — identical columns (File name/
  Info/Expected file name), identical status icons/colors, identical
  selection → ROMs pane → detail pane flow. Only which entries feed the
  tree changes: `databaseFilteredEntries` now also scopes by folder when
  one's selected (an entry's `path` must start with that folder's path),
  in addition to the existing status/category filters — all three axes
  combine. A missing rom (no `path` at all — found nowhere) stays visible
  regardless of which folder is selected, since excluding it would make a
  real gap silently vanish just by picking a folder.
- **"Database"/"Rom files" section headers now collapse/expand** on click
  (a chevron toggles per section) instead of always being fully expanded.

### Changed — Database tree now has two real root nodes, RomCenter-style

- The left pane was a single flat "Database" category list. Replaced with
  a `List` of two `Section`s matching a reference RomCenter screenshot the
  user provided: **Database** (the DAT category filters — now including a
  new **Verified games** case, only games where *every* rom actually
  matched by both name and hash, not just individually-correct rom rows
  from an otherwise-incomplete game) and **Rom files** (one leaf per
  configured ROM folder, informational — not a filter, since there's
  nothing to select).

### Changed — Games panel columns, ClrMamePro/RomCenter-style

- Replaced the "Game"/"Region"/"Language" columns in the left-hand Games
  tree with **File name** (the archive actually found on disk for this
  game, if any), **Info** (a one-line status), and **Expected file name**
  (the `<game>.zip` the DAT implies). Region/Language never applied to
  MAME DATs anyway (see the Fixed section above/`DEVELOPER-NOTES.txt`), so this
  isn't a loss for that use case; it matches a reference scanner-view
  screenshot the user provided.
- **Info** now distinguishes 5 real categories instead of 4: **Ok**,
  **Incomplete (rom missing)**, **Bad file name** (the archive itself is
  misnamed — its contents, once matched by hash, are a real known game),
  **Rom need fix** (the archive's own name is correct, but one or more
  roms *inside* it are misnamed), and **Unknown game** (an archive that
  matches no DAT game at all). Each unrecognized archive is now its own
  row (sorted in alongside real games alphabetically) instead of being
  dumped into one combined "Surplus files" bucket, matching a reference
  screenshot the user provided of a real scanner's results view.
- **`ROMMatcher`**: detecting "Bad file name" required a second look at
  the archive-scoping fix above — restricting a game to only its own
  same-named archive (needed to stop cross-machine ROM theft) also broke
  detecting a whole archive renamed by the user, since the renamed
  archive's name no longer matches any game. Fixed by allowing a
  fallback to *unclaimed* archives only — an archive whose name matches
  no DAT game at all isn't "claimed" by anyone, so it's fair game for a
  different game's rom to resolve from (the renamed-archive case);
  an archive whose name matches some other real DAT game stays
  off-limits, preserving the original theft fix. 2 new tests (145 total)
  cover both the steal-prevention regression and the renamed-archive
  case; verified the real MAME/Neo-Geo scan is unaffected (still 308
  correct / 0 incorrect / 0 surplus).

### Fixed — app hang when browsing a large real MAME DAT's game tree

- `LibraryDetailView`'s `gameNodes` (the parent/clone game tree shown in the
  "Games" pane) was a computed `var`, rebuilt from scratch — dictionaries,
  filtering, recursive node construction — on every SwiftUI `body`
  evaluation, which happens far more often than the underlying data
  actually changes (any hover, focus change, or unrelated state update).
  Invisible with a small hand-built test DAT; with a real MAME DAT's full
  game list (tens of thousands of games), this pegged the main thread
  rebuilding the same huge tree over and over, hanging the app at ~100%
  CPU. Now cached in `@State`, recomputed only when the report or an
  active filter actually changes.

### Added — SQLite persistence of the last scan per system

- **`AuditReportDatabase`** (Core): persists every configured system's last
  audit — every `AuditEntry` plus which DAT produced it and when — using
  Darwin's built-in `SQLite3` module directly (`import SQLite3`, no
  Homebrew/vendored dependency). Schema-versioned (`schema_version` table,
  migration-ready). One shared `romforge.sqlite3` (`AuditDatabaseLocation`,
  App layer) instead of one file per system.
- Opening a previously-scanned system now shows its full last results
  (games list, roms list, status counts, DAT header) immediately —
  `LibraryViewModel.loadPersistedReport(system:)`, called on
  `LibraryDetailView`'s `onAppear`. A real Scan still always re-derives
  everything from disk and overwrites the persisted row.
- Retired the earlier per-system `SystemStatusStore` JSON files — the
  sidebar's status dot now reads the same `AuditReportDatabase`, so there's
  one persistence mechanism for "last known status," not two.
- 6 new tests (round-trip incl. nils/special fields, never-scanned →
  `nil`, saving replaces rather than appends, `removeSystem`, cross-system
  isolation, persists across reopening the same file). 143 tests total.
  Verified live in the real app: Add System → Scan → quit → relaunch shows
  the full persisted report immediately, without touching Scan again.

### Added — GUI polish + hardening (from reviewing an external RomManager C#/.NET prototype)

The user shared a separate, unrelated prototype ("RomManager", C#/.NET 9 +
Avalonia + SQLite, an early uncompiled scaffold from another session) for
inspiration. No code was ported (different language/platform entirely) —
its design ideas were compared against ROMForge's actual current GUI/Core
state (audited first, not assumed), and 6 concretely-scoped items were
implemented:

- **Worst-status aggregation, now reusable Core API**: `AuditStatus.worst(among:)`
  and `AuditReport.worstStatus` (missing > incorrect > correct/surplus,
  same severity order the game tree already used internally) — the game
  tree's own aggregation now calls this shared helper instead of a
  duplicated private one, and the system's overall worst status is shown
  as a badge next to the DAT header in `LibraryDetailView` and as a
  colored dot per system in the sidebar (`ContentView`).
- **Persisted last-scan status per system**: new `SystemStatusStore` (App),
  same per-system-JSON pattern as `ScanCacheLocation` — lets the sidebar
  show a status dot without eagerly rescanning every configured system;
  removed when its system is removed. Verified live: dot appears
  correctly on a cold relaunch (reflects the last real scan), through a
  real Add System → Scan → quit → relaunch cycle in the actual app.
- **Real scan progress**: new `ScanProgress`/`ScanProgressCounter` (Core) —
  a thread-safe, throttled (~200 updates max) completed/total counter
  shared across `FileHasher`'s concurrent workers and
  `CollectionHasher`'s zip-entry hashing, so a scan doing both loose-file
  and zip-entry hashing reports one continuous count instead of two
  resetting phases. Replaces the bare spinner overlay with an actual
  progress bar + "Hashing N of M files…" during the hashing phase
  (folder enumeration itself stays a quick indeterminate spinner — it's
  fast enough not to need its own granular progress).
- **Persistent log panel**: `LibraryViewModel` now collects timestamped
  log lines (scan start, done-with-counts, or failure) shown in a new
  scrolling panel next to the ROM detail pane in `LibraryDetailView`.
  Verified live in the running app.
- **XXE hardening**: `LogiqxDATParser`/`MAMEListXMLParser`/`SoftwareListParser`
  now explicitly set `shouldResolveExternalEntities = false` and
  `externalEntityResolvingPolicy = .never` on their `XMLParser` (Foundation
  already defaulted to this, but it wasn't explicit in code).
- **Zip-bomb guard**: `ZipArchiveHasher` now aborts extraction
  (`ZipArchiveError.suspectedZipBomb`) if an entry's real decompressed byte
  count exceeds its own declared (attacker-controlled) size by more than
  10x — a ZIP's central directory size field can't be trusted as a hard
  cap, but real ROM/CD dumps can legitimately be many GB, so this isn't a
  fixed absolute limit. 1 new test (real payload wildly exceeding a
  deliberately-lied-about declared size).
- **Zip-entry hashing parallelized**: `CollectionHasher` previously hashed
  zip entries serially even though loose files were already concurrent;
  now uses the same bounded `TaskGroup` pattern as `FileHasher` (each
  `ZipArchiveHasher.hash` call reopens its own `Archive` handle, so entries
  across different — or the same — zips are safe to decompress in
  parallel). 1 new test confirms correctness across 24 entries spread
  over 6 zips hashed concurrently.
- 137 tests total (Core, up from 130); Xcode app project rebuilt and
  manually exercised end-to-end in the real running app (Add System → DAT
  auto-load → Scan → progress bar → log panel → status badge → game/rom
  selection → detail pane), not just unit-tested.

### Research (no code changes)

- Deep research pass into what a genuine functional replacement for
  ClrMamePro/RomCenter would require — not just visual similarity. Six
  parallel research efforts against ClrMamePro's real docs/forums,
  RomCenter's real docs/forums, MAME's/libchdr's actual source code,
  RomVault's docs, and DAT format specs (Logiqx DTD, TOSEC, No-Intro,
  Redump, MAME software lists). Findings, priority-ranked, are documented
  in DEVELOPER-NOTES.txt's new "Path to a full ClrMamePro/RomCenter replacement"
  section — covering a third DAT dialect ROMForge doesn't parse (MAME
  software lists), a Logiqx-parser permissiveness gap found in a live
  Redump DAT, the full CHD codec spec with a recommendation to wrap
  `libchdr` rather than reimplement, specific merge-mode edge cases/bugs
  from both real tools to deliberately avoid repeating, a fixdat-export
  opportunity neither tool reliably ships, and a validated mtime+size
  scan-cache strategy. No code was changed in this pass — it's the
  evidence base for what to build next, in what order.

### Added

- **CHD v5 hunk reading, tied together end to end** (Core — see DEVELOPER-NOTES.txt
  for the full honest scope of what remains environment-blocked): building
  on the hunk-map decoder (`CHDBitReader`, `CHDMapHuffmanDecoder`,
  `CHDV5MapReader`, all ported faithfully from MAME's real source), this
  pass added the pieces needed to actually read a hunk's decompressed
  bytes, not just locate it:
  - `CHDCRC16` — MAME's `util::crc16_creator` (CRC-16/CCITT-FALSE),
    confirmed against its published external check value; `CHDV5MapReader`
    now verifies a decoded map against the format's own `mapcrc` field.
  - `CHDZlibDecompressor` — CHD's zlib codec confirmed from real source to
    use raw DEFLATE (`deflateInit2(..., -MAX_WBITS, ...)`); implemented via
    a new `CZlib` SPM system-library target wrapping macOS's built-in
    `libz` (no Homebrew/vendored dependency). Tested against a real,
    independently Python-generated raw-deflate buffer.
  - `CHDHeader.mapOffset` (previously unread) and new `CHDHunkReader`,
    which opens a real CHD v5 file and decompresses hunks on demand for
    `COMPRESSION_NONE`, `COMPRESSION_TYPE_0`/zlib, and `COMPRESSION_SELF`;
    `COMPRESSION_PARENT` is implemented (resolves against another
    `CHDHunkReader` passed as `parent:`) but untested against a real
    parent/diff-CHD pair.
  - End-to-end proof: since no real CHD file exists in this environment,
    hand-assembled a complete, byte-accurate synthetic CHD v5 file (real
    header, real map header, a provably-valid compressed map, the same
    verified raw-deflate fixture) and confirmed `CHDHunkReader` correctly
    reads back its NONE/zlib/SELF hunks.
  - 125 tests total (Core); Xcode app project rebuilt to confirm the new
    `CZlib` system-library target doesn't break the app — it builds clean.
  - Still genuinely blocked here, not just deferred: LZMA hunk bodies
    (needs Homebrew `xz`, avoided for portability), MAME's own Huffman
    codec for hunk bodies, FLAC (not installed, none vendored),
    CD-composite codecs, and validation against any real, legally-obtained
    CHD file. Not yet wired into `CHDMatcher`/the scan pipeline — remains a
    standalone capability pending a product decision on what ROMForge
    should actually do with decoded hunk content.
- **TorrentZip writer** (Core): `TorrentZipWriter`/`TorrentZipEntry` produce
  archives conforming to the real TorrentZip standard (spec read from
  wiki.romvault.com, mirroring the original `trrntzip` README) — fixed
  12/24/1996 11:32 PM timestamp, fixed flags, deflate method 8 always
  (even zero-byte entries), lowercase-sorted entry order with `\`→`/`
  normalization and redundant-directory filtering, and the
  `TORRENTZIPPED-<CRC32>` EOCD comment. New `DeflateCompressor` (raw
  DEFLATE via the same `CZlib` system-library target added for CHD's zlib
  decompressor — no new dependency). 5 tests, including one verifying the
  output against the project's existing, independent `ZIPFoundation`
  dependency (open/list/extract), not just self-checking. 130 tests total.
  Honestly documented limitation: uses macOS's current system zlib rather
  than the spec's referenced zlib 1.1.3, so output is a valid,
  spec-conforming TorrentZip but not guaranteed byte-identical to a real
  `trrntzip`/RomVault-produced file for the same content. Not yet wired
  into any rebuild/export feature — the app has none yet (still read-only).
- **Scan cache (mtime+size → hash)**: new `ScanCache` (Core), a
  JSON-persisted `[path → (size, mtime, hash)]` map, validated against
  RomVault's own documented strategy of only rehashing new/changed files.
  `ScannedFile` gained a `modificationDate` field; `FileHasher`/
  `CollectionHasher` serve a cached hash (skipping extraction entirely for
  an unchanged zip entry) instead of recomputing it when size+mtime match.
  One cache file per configured system, loaded before a scan and saved
  after; removing a system removes its cache too. 6 tests (116 total).
  Verified end to end in the real app: corrupted a ROM's content while
  preserving its exact mtime — rescanning still showed `Correct` (served
  from cache); then changed the mtime and rescanned again — correctly
  flipped to `Missing`/`Surplus` (cache invalidated, rehashed for real).
- **Merge-mode layout fixed and wired into `DATLoader`**: `MAMESetLayoutPlanner`
  existed in Core but was never called by the app. Fixed three real bugs
  in it (matching documented real-world ClrMamePro/RomCenter bug reports)
  and wired it into `DATLoader`'s MAME `-listxml` conversion:
  - a merged-set hash collision (same rom filename, different content
    across parent/clone) is no longer silently dropped — it's namespaced
    (`cloneName/romName`) instead of one version disappearing;
  - split mode now respects the DAT's `merge="..."` marker (new
    `DATRom.mergeName`) instead of returning every rom a machine declares —
    **this was a live audit-correctness bug**: scanning a real
    split-organized MAME collection could wrongly report a clone's
    parent-inherited files as missing;
  - non-merged now includes device (`device_ref`) roms too, not just the
    BIOS/parent chain, so it's actually self-contained.
  6 tests added (110 total). Verified end to end in the real app: a
  parent + clone fixture where the clone declares a `merge=`-marked
  inherited rom, with only each game's own file on disk, scanned to
  `Correct: 2, Missing: 0, Surplus: 0` — the clone correctly stopped
  demanding a file it was never supposed to have.
- **`HeaderSkipRule` wired into `ROMMatcher`**, loose files and zip entries,
  including Genesis `.smd`: a headered console dump (iNES 16-byte, Lynx
  64-byte, SNES/GB/PCE/SMS 512-byte copier header, or Genesis's
  interleaved `.smd`) now matches a headerless DAT entry, whether it's a
  loose file or inside a `.zip`. `HeaderSkipRule`'s API changed from taking
  a full `Data` buffer to `(fileSize, headBytes)` so detection doesn't
  require loading a large ROM into memory. New `HeaderStrippedHash` type;
  `FileHasher.hash(files:)` and `ZipArchiveHasher.hash` both compute it
  alongside the raw hash when a rule matches (the zip path only pays for a
  second extraction when a header is actually detected); `ROMMatcher`
  indexes and matches on both. New `GenesisSMDConverter` de-interleaves the
  512-byte-header + 16KB-block `.smd` format (studied from the same
  RomcenterPlugins source as the other rules), wired in as its own path
  since it reorders content rather than just trimming a header. 9 tests
  (106 total).
- **MAME Software List parser**: `SoftwareListParser` (Core) reads a third
  DAT dialect — `hash/*.xml`/`-listsoftware` output, root `<softwarelist>`
  — used for cartridge/disk/cassette software on the non-arcade systems
  MAME emulates. Structurally distinct from Logiqx and `-listxml`: a
  `<software>` can have several `<part>` elements (each a separate physical
  medium), flattened into one `DATGame` since ROMForge's generic model has
  no part/interface concept. Lenient about roms missing `name`/`size`
  (loadflag continuation/fill entries) — skipped, not treated as malformed.
  `DATLoader` tries it as a third fallback; `romforge-cli` now goes through
  `DATLoader` instead of calling `LogiqxDATParser` directly, so it exercises
  the same chain the app does. 7 tests (97 total).
- **Fixdat export**: `FixDatExporter` (Core) generates a normal Logiqx-DAT
  containing only the missing/incorrect entries from a scan, grouped by
  game — the "gap" you'd hand to another tool or another source collection.
  Round-trips through `LogiqxDATParser`. New "Export Fixdat" toolbar button
  next to Export Report. 4 tests (90 total). This is something neither
  RomCenter nor ClrMamePro reliably ship (RomCenter promised it twice in
  forum threads, 2011 and 2018, with no confirmation it was ever delivered)
  — see DEVELOPER-NOTES.txt's research section for sources.
- `HeaderSkipRule` (Core, detection primitive — not yet wired into the
  matcher/app): studied RomCenter's own signature-plugin sources
  ([github.com/ebolefeysot/RomcenterPlugins](https://github.com/ebolefeysot/RomcenterPlugins),
  GPL-3.0, `Goodxxx/fmt/*.cpp`) for the exact console header conventions
  Goodxxx/clrmamepro/RomCenter already agree on: iNES (16 bytes, `NES\x1A`
  magic), Atari Lynx (64 bytes, `LYNX` magic), and the 512-byte "copier
  header" shared by SNES/Game Boy/PC Engine/Master System dumps (detected
  by file size, `size % 1024 == 512`, no magic). 7 tests. Genesis's
  interleaved `.smd` format and rarer formats (7800, PSID, FDS) from the
  same plugin collection were left out of this pass. **This is a detector
  only** — `ROMMatcher` doesn't call it yet, so a headered console dump
  still won't match a headerless DAT entry today; wiring it in needs
  `FileHasher` to also produce a header-stripped hash+size per file (see
  DEVELOPER-NOTES.txt).
- CHD/sample/bad-dump **categorization** (Core + App), rounding out the
  "Database" tree to all 7 of RomCenter's original categories. Both DAT
  parsers now read a rom's `status="baddump"/"nodump"` attribute
  (`DATRom.status: RomDumpStatus`), `<disk>` (already parsed for MAME,
  newly added to `LogiqxDATParser`), and `<sample>` (`DATGame.disks`/
  `hasSamples`). Threaded through `AuditEntry.hasCHD`/`hasSamples`/
  `isBadDump`. **Important limitation, spelled out in DEVELOPER-NOTES.txt**: this is
  presence-only, from what the DAT declares — it is NOT CHD file
  verification, NOT sample-file checking. ROMForge still doesn't look for
  a `.chd` file on disk, read one, or verify a sample exists; the "Games
  with CHD"/"Games with samples" filters only tell you which games *need*
  one, same honesty boundary as the already-existing "Bios files" filter.
  79 tests (2 added: DAT parsing of status/disk/sample, `AuditReporter`
  propagation).
- `DATGame.isBios` (Core): threaded from `MAMEMachine.isBios` through
  `DATLoader` into `AuditEntry.isBios`, so the app can tell BIOS sets apart
  from regular games. Always `false` for Logiqx/ClrMamePro DATs, which have
  no such concept.
- "Database" category tree (leftmost pane of `LibraryDetailView`), copying
  RomCenter's own left-hand panel (per
  [romcenter.com/forum/viewtopic.php?t=3459](https://www.romcenter.com/forum/viewtopic.php?t=3459)):
  All games / Originals / Clones / Bios files. Combines with the existing
  status filters (e.g. Clones + Incorrect). RomCenter's "Games with CHD",
  "Games with samples" and "Games with bad dumps" are intentionally left
  out — ROMForge doesn't parse disk/sample/baddump data yet, and faking
  those categories would misreport the collection (see DEVELOPER-NOTES.txt).
- `AuditEntry.expectedSize`/`actualSize` (Core): threaded from `DATRom.size`
  and the scanned/hashed file's size, so the app can show a "Size" column.

### Changed

- Right-hand ROM table in `LibraryDetailView` polished to match RomCenter's
  own file list more closely (per a screenshot the user shared): separate
  "File name" (actual on-disk name) and "Rom name" (expected DAT name)
  columns instead of one combined "Name", plus new "Size" and "Crc/SHA-1"
  columns. Each row is now tinted with its status color (green/yellow/red/
  gray, at low opacity) across all columns, not just the leading icon.
  RomCenter's "Merge" checkbox column was left out — it drives merge-set
  rebuilding, which doesn't apply while `modificationsEnabled` is `false`.

- `LibraryDetailView` rebuilt as a RomCenter-inspired two-pane layout
  (adapted to native macOS, via `HSplitView`): a left "Games" tree (parent
  games with clones nested underneath, plus a "Surplus files" bucket) and a
  right-hand pane listing the ROM files belonging to whichever game is
  selected on the left — mirroring RomCenter's "Selection"/set-detail split
  instead of mixing games and ROMs into one combined tree. The existing
  filterable status labels (Correct/Incorrect/Missing/Surplus) are
  unchanged and still filter the games list. Each ROM row shows an
  "Info" column with RomCenter-style wording ("Ok" / "Bad name" / "Missing"
  / "Not needed here"). `AuditEntry` isn't `Identifiable`, so the right-hand
  table wraps it in a small internal `RomRow`. Verified end to end against a
  synthetic MAME-format DAT (`mslug` parent, `mslugx` clone): games list
  populated and grouped correctly, selecting a game populated its own ROM
  list on the right, status counts and the view-only banner rendered as
  expected.

### Added

- Project scaffold: XcodeGen `project.yml`, `ROMForgeCore` SPM package,
  `ROMForge` app target, GPLv3 license.
- `ROMForgeCore/DAT`: model (`DATFile`, `DATHeader`, `DATGame`, `DATRom`) and
  `LogiqxDATParser`, an `XMLParser`-based reader for Logiqx/ClrMamePro-style
  DATs (No-Intro, Redump, TOSEC, FBNeo). Handles `<game>`/`<machine>` roots,
  `cloneof`/`romof` attributes, and normalizes CRC/MD5/SHA1 to lowercase.
- `romforge-cli`: minimal executable to parse a DAT file from the command line.
- Unit tests covering well-formed parsing, malformed XML, a missing root
  element, and a `<rom>` missing its `size` attribute.
- `ROMForgeCore/Scanner`: `FolderScanner`, a recursive folder walker producing
  `ScannedFile` entries (path, name, size) for loose files, skipping hidden
  files. Archive scanning (ZIP/7z/CHD) is deferred to later phases.
- Documented long-term UI direction: visually rich per-game presentation
  (box art, screenshots, metadata) inspired by Batocera.linux, explicitly
  scoped out from becoming a ROM launcher/frontend.
- `ROMForgeCore/Hash`: `CRC32` (streaming zlib/ISO-3309 variant) and
  `FileHasher` (CRC32 + MD5 + SHA1 via CryptoKit), hashing either an in-memory
  buffer or a file streamed in fixed-size chunks so large ROMs never load
  fully into memory. Verified against the standard "123456789" test vectors.
- `ROMForgeCore/Matcher`: `ROMMatcher` compares hashed local files against a
  DAT's expected ROMs on size + declared hashes (CRC/MD5/SHA1) — never on
  filename alone — classifying each expected ROM as correct, misnamed (hash
  matches, name differs) or missing, and collecting unmatched local files as
  surplus. Each local file is consumed by at most one match.
- `ROMForgeCore/Reports`: `AuditReporter` collapses a `MatchReport` into a
  flat, exportable `AuditReport` (correct / incorrect / missing / surplus
  entries plus precomputed counts). **Closes the v0.1 core audit pipeline**:
  DAT → Scanner → Hash → Matcher → Reports is now fully implemented and
  tested end to end in `ROMForgeCore`.
- `ROMForgeCore/Rebuilder`: `RebuildPlanner` turns a `MatchReport` into a plan
  of `RebuildOperation`s (rename misnamed files in place; copy or move
  matched ROMs into `<destination>/<game>/<rom name>`), and `RebuildExecutor`
  applies a plan to the real filesystem. Never overwrites an existing
  destination — a collision is always a thrown error, not a silent clobber.
  **Closes v0.2** (automatic renaming, move/copy files).
- Added [ZIPFoundation](https://github.com/weichsel/ZIPFoundation) (MIT) as a
  dependency for ZIP support.
- `ROMForgeCore/Archive`: `ZipArchiveScanner` lists file entries inside a ZIP
  without decompressing them; `ZipArchiveHasher` streams an entry's
  decompressed content through CRC32/MD5/SHA1 without extracting to disk.
  `FileHasher` and the archive hasher now share one `StreamingHasher`.
- `RebuildPlanner.planRebuildAsZip` + a new `RebuildOperation.createArchive`
  case pack every matched ROM of a game into its own `<game>.zip` — the
  layout most emulators expect (set reconstruction).
- `ROMForgeCore/Reports`: `DuplicateDetector` groups hashed local files by
  SHA1, surfacing sets of two or more files with identical content
  regardless of filename. **Closes v0.3** (ZIP scanning/rebuilding, set
  reconstruction, duplicate detection).
- `ROMForgeCore/Archive/SevenZip`: 7z support via the system's `7zz`/`7z`
  binary (not bundled). `SevenZipLocator` checks known Homebrew paths and
  `PATH`, then validates each candidate is genuinely the **official** 7-Zip
  (https://www.7-zip.org) by running it and checking for its "Igor Pavlov"
  copyright banner — a same-named but unrelated binary is rejected, not
  trusted by filename alone. If nothing official is found, it reports how to
  install it: `brew install sevenzip` (confirmed to build from the official
  7-zip.org source, same version as the upstream release) or the direct
  https://www.7-zip.org/download.html link. `SevenZipRunner` shells out
  safely (stderr drained on a background queue to avoid pipe deadlocks).
  `SevenZipArchiveScanner` parses `7zz l -slt` output; `SevenZipArchiveHasher`
  extracts an entry to stdout (`7zz e -so`) and hashes it.
- `SevenZipInstaller.installViaHomebrew` offers a one-click install path for
  the future UI: runs `brew install sevenzip` — the formula name is
  hardcoded, never built from input, so this can only ever install the
  official 7-Zip formula. `BrewLocator` finds the `brew` executable itself
  (known paths + `PATH`), separate from `SevenZipLocator`.
- **Wired `ROMForgeCore` into the app.** `LibraryViewModel` (Observation,
  `@MainActor`) drives: pick a DAT/ROM folder (`NSOpenPanel`), Scan (parses
  the DAT, scans the folder, hashes every file, matches, generates the audit
  report — off the main thread via `Task.detached`), Fix (plans and executes
  repair operations, then rescans), Export Report (CSV via `NSSavePanel`).
  `ContentView` replaces the placeholder with the DAT/folder pickers, a
  ✔/⚠/✖/? status summary, a `Table` of audit entries, and a Scan/Fix/Export
  toolbar — matching the original wireframe. Verified end to end in the
  built app against a real DAT + ROM folder fixture (correct, renamed,
  missing and surplus all classified correctly; Fix renamed the
  misnamed file on disk and the rescan reflected it).
- **Systems sidebar.** `RomSystem` (name + DAT URL + ROM folder URL) and
  `SystemLibraryStore` (JSON persistence in Application Support — a plain
  JSON list is proportionate here; the SQLite/SwiftData catalog in the
  roadmap is a v2.0+ concern for scraped metadata, not this). `ContentView`
  is now a `NavigationSplitView`: a sidebar lists configured systems
  (add via `AddSystemSheet`, remove via context menu) and the detail pane
  (`LibraryDetailView`) runs the Scan/Fix/Export workflow for whichever
  system is selected. Verified end to end in the built app: added a system,
  scanned it, quit and relaunched — the system and its DAT/folder survived.
- **Detail pane.** `AuditEntry` (Core) now carries expected CRC32/MD5/SHA1
  (from the DAT) and actual CRC32/MD5/SHA1 (from the hashed local file) —
  `expected*` is nil for surplus files (the DAT says nothing about them),
  `actual*` is nil for missing ROMs (no local file to hash). The results
  table is now selectable; the bottom detail pane shows the selected row's
  name, game, DAT, path and all three hash pairs, matching the original
  wireframe's "Panel inferior" spec. Verified end to end in the built app.
- `ROMForgeCore/DAT/GameNameTagParser`: reads region and language(s) from a
  game's name/description using the No-Intro/TOSEC parenthesized-tag
  convention (e.g. `"Final Fantasy VII (Europe) (En,Fr,De,Es,It)"`) — DATs
  don't carry these as dedicated XML fields. The results table now has
  Region and Language columns. Verified end to end in the built app.
- `ROMForgeCore/Archive/CHD`: `CHDHeaderReader` parses the CHD v5 header
  (124 bytes, big-endian — offsets verified directly against MAME's
  `src/lib/util/chd.h`/`chd.cpp` source, not guessed) to read `logicalbytes`,
  `hunkbytes`, `unitbytes`, `rawsha1`, `sha1` and `parentsha1`. `CHDMatcher`
  compares a MAME DAT's expected `<disk sha1="...">` directly against a
  scanned `.chd` file's header `sha1` — no hunk decompression needed, since
  CHD already stores that hash itself (the same approach clrmamepro/RomVault
  use). Decoding hunk content for extraction/rebuilding remains a distinct,
  deferred milestone. Covered by synthetic byte-exact v5 headers built in
  tests (no real CHD file needed).
- Added `DEVELOPER-NOTES.txt` (TESTING): a manual testing checklist for real ROM
  collections. Every automated test uses synthetic fixtures — nothing has
  been run against a real ROM/BIOS/CHD collection yet, since that requires
  ROM files that cannot be legally sourced.
- App icon: `Scripts/make-appicon.sh` generates `AppIcon.appiconset` from a
  1024×1024 source PNG, built from the icon provided in
  `Icons/App/rom_manager_icon_1024.png`. Verified it renders correctly on
  the built app.
- App icon replaced with `Icons/App/ROM1.png` (a hard hat on a microchip),
  a better fit for the project. The source photo was 1664×928 (not square,
  no alpha, white studio backdrop) — background removed (near-white,
  low-saturation pixels made transparent with a feathered edge so the
  helmet's yellow highlights and the chip's metal pins are never touched),
  center-cropped to a square, resized to 1024×1024, and masked into the
  macOS rounded-square (squircle) shape before regenerating
  `AppIcon.appiconset`. Saved as `Icons/App/rom1_icon_1024.png`. Verified on
  the built app (app switcher, against the system's own dark background).

### Performance pass

- `ROMMatcher` no longer does a linear scan + O(n) array removal per ROM
  (quadratic against a large DAT/collection). It now indexes hashed files
  by CRC32/MD5/SHA1/size once up front and looks up candidates through that
  index, with a `consumed` bit array instead of mutating the file list —
  same matching semantics (verified by the existing test suite), just no
  longer quadratic.
- `AuditReporter` computed correct/incorrect/missing/surplus counts with
  four separate full passes over `entries` (`filter { }.count` ×4); replaced
  with a single pass.
- `FileHasher.hash(files:)`: hashes many files concurrently (bounded to the
  machine's core count, chunked and reassembled in original order) instead
  of one at a time — a real bottleneck for large collections, since hashing
  is I/O- and CPU-bound per file and independent across files. Verified
  against sequential hashing for correctness (same result, same order).
  `LibraryViewModel.scan` now uses it instead of a sequential `map`.
- `LibraryDetailView`: `GameNameTagParser.parse` was called twice per row
  (once for the Region column, once for Language) on every table render;
  now parsed once per row when building `rows`. Selecting a table row did a
  linear scan rebuilding the whole `rows` array; since `AuditRow.id` is the
  entry's own index, selection is now a direct array lookup.
- `ROMForgeCore/DAT/MAME`: `MAMEListXMLParser` reads `mame -listxml` output
  into a `MAMEDataset` of `MAMEMachine`s — the BIOS/hardware superset of the
  generic Logiqx schema (`isbios`, `biosset`, `device_ref`, `disk`,
  `romof`/`cloneof`). `BIOSResolver` follows `romof` links to resolve a
  machine's full dependency chain (parent set and/or required BIOS) in one
  mechanism. **Closes v0.4** except CHD, deferred to its own milestone.
- `ROMForgeCore/DAT/MAME`: `SetMergeMode` (split/nonMerged/merged) and
  `MAMESetLayoutPlanner`, which computes each machine's output ROM list
  under a merge mode as a plain `DATGame` — so the existing Matcher and
  Rebuilder need no changes to support set variants. **Closes v0.5.** The
  `ROMForgeCore` audit/rebuild pipeline (v0.1–v0.5) is now feature-complete;
  what remains for v1.0 is wiring it into the SwiftUI interface.

### Multiple ROM folders per system

- `RomSystem.romFolderURL` → `romFolderURLs: [URL]` — splitting a collection
  across several folders (different drives, region subfolders) is common.
  Custom `Codable` conformance still reads old single-folder `systems.json`
  entries (falls back to the legacy `romFolderURL` key as a one-element
  list), so existing configured systems aren't lost.
- `FolderScanner.scan(folders:)` scans and concatenates several folders.
- `AddSystemSheet`: the single "Select ROM Folder…" button is now a
  "ROM Folders" list with "Add Folder…" (multi-select `NSOpenPanel`) and a
  remove button per entry.
- `LibraryViewModel.scan` and `LibraryDetailView`'s folder display updated
  for the list. Verified end to end: a system with two separate folders and
  one DAT scans both, classifies correct/incorrect properly across them,
  and Fix renames the misnamed file in whichever folder it actually lives in.

### RomCenter-style tree + filterable status labels

- `AuditEntry.cloneOf` (Core): propagated from the DAT's `cloneof`/`romof`
  via `AuditReporter`, so a UI can group clone sets under their parent
  without re-deriving it from the DAT separately.
- `LibraryDetailView`'s flat table is now a tree (`Table(_, children:)`):
  parent games at the top level, clone games nested under their parent
  (recursively, in case of clone-of-clone data), and each game's own ROMs as
  leaf rows underneath. A "Surplus files" bucket holds game-less entries.
  Verified end to end with a real parent/BIOS/clone MAME set (`neogeo` →
  `mslug` → `mslugx`, expandable, correctly nested).
- The Correct/Incorrect/Missing/Surplus status labels are now buttons:
  clicking one filters the tree to just that status; clicking the active
  one again (or "Clear filter") shows everything. Verified end to end.
- `RomSystem.category` (optional, empty by default): groups the sidebar
  into sections (e.g. "Nintendo", "SNK") instead of one flat list, set via
  a new field in the Add System sheet (with existing categories offered as
  quick-fill buttons). Old `systems.json` entries without a category decode
  as uncategorized. Verified end to end (category persisted, sidebar
  grouped under it after a real add + rescan).

### View-only mode; DAT picker wording

- **ROMForge no longer modifies ROM files, at the user's request.**
  `LibraryViewModel.modificationsEnabled = false` gates `fix()` — it now
  returns immediately with an explanatory message instead of running any
  rename. The Fix button is disabled in the UI (with a tooltip explaining
  why), and a visible "View-only mode" notice sits under the folder list.
  This is a single switch to flip back on later; nothing else changed about
  how repairs are planned.
- Confirmed `.dat`/`.xml` were already both supported regardless of
  extension (the picker has no content-type filter, and `DATLoader` detects
  format by content, not extension) — reworded the picker's helper text to
  say so explicitly instead of implying "XML DAT" only.

### MAME DAT auto-detection + ZIP scanning wired into the app

- **Root cause of "Scan does nothing":** the app's scan pipeline only parsed
  Logiqx/ClrMamePro XML DATs; a MAME `-listxml` DAT (root `<mame>`, not
  `<datafile>`) failed to parse immediately, and only loose files were ever
  scanned — a `.zip` full of ROMs was hashed as one opaque blob (never
  matching any DAT entry) instead of having its contents examined.
- `ROMForgeCore/DAT/DATLoader`: tries the Logiqx parser first, falls back to
  `MAMEListXMLParser` on failure (cheap and reliable, since a MAME dump's
  root element fails the Logiqx parse right away), converting to the same
  generic `DATFile`/`DATGame` model everything else already uses. Device
  machines (MAME's internal sub-components, not real games/BIOS) are
  excluded.
- `ROMForgeCore/Archive/CollectionHasher`: hashes loose files directly and
  expands `.zip` archives, hashing each entry individually instead of the
  archive as a whole — a zip entry's `HashedFile.file.url` points at the
  containing archive (there's no standalone file for one entry), which
  callers must account for before planning any file operation on it.
- `LibraryViewModel` now calls `DATLoader`/`CollectionHasher` instead of
  `LogiqxDATParser`/`FileHasher` directly. `fix()` skips any repair that
  would rename a `.zip`/`.7z` file itself (an archived entry's misnamed ROM
  isn't repairable yet) and reports how many were skipped instead of
  silently corrupting the archive.
- Verified end to end in the built app with a MAME-format DAT (root
  `<mame>`) and a ROM packed inside a `.zip`: the DAT loaded as "MAME"
  (no parse error), and the zipped ROM matched correctly with its path
  shown as the containing archive.

### Fixed

- **DAT picker silently hid `.dat` files.** `AddSystemSheet`'s "Select DAT…"
  panel restricted `allowedContentTypes` to `.xml`, but a `.dat` file's
  UTI doesn't conform to `public.xml` even when its content is XML — the
  panel showed it dimmed/unselectable, so `.dat` DATs (the most common
  extension for No-Intro/TOSEC/MAME DATs) could never be picked at all.
  Removed the content-type restriction entirely; real validation happens
  when the file is parsed, with a clear error if it isn't a valid DAT.
  Verified against a real MAME DAT file.
