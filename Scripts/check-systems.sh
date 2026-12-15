#!/bin/bash
# ROMForge — regression check for systems that already work.
# Copyright (C) 2026 Jensy Leonardo Martínez Cruz — GPLv3, no warranty.
#
# Runs the per-system regression scenarios plus the suites around matching, hashing, the scan
# cache and fixing. Offline and fast (no NAS, no emulator). Run it before and after touching
# ROMForgeCore/Sources or adding a system; a failure means an existing system's behaviour changed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/ROMForgeCore"

echo "▸ System regression scenarios and the suites they depend on…"
swift test --filter 'SystemRegression|CueSheet|ROMMatcher|RebuildPlanner|RebuildExecutor|AuditReporter|ScanCache|CollectionHasher|CHDDiscImage' 2>&1 \
  | grep -E 'error:|✘|Test run' || true

# `grep` hides the exit code; decide from a second, quiet run so the script fails when a test does.
if swift test --filter 'SystemRegression|CueSheet|ROMMatcher|RebuildPlanner|RebuildExecutor|AuditReporter|ScanCache|CollectionHasher|CHDDiscImage' >/dev/null 2>&1; then
  echo "✔ Existing systems unchanged."
else
  echo "✘ A regression scenario failed — an existing system's behaviour changed. Run:"
  echo "    cd ROMForgeCore && swift test --filter SystemRegression"
  exit 1
fi
