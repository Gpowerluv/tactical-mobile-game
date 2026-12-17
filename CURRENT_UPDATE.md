# Ready-to-run repository repair

This repair was prepared against upstream commit `72d007cb23725da44f46e27f8078478fb7e008d5` on local branch `fix/ready-to-run-engine`.

## Repaired

- Restored missing runtime and test files under their correct folders.
- Replaced outdated scenes and the overwritten project README.
- Removed 55 byte-identical duplicate/retired copies after verifying their contents are retained in the corrected source.
- Preserved obsolete repair workflows, their uploaded ZIP and instruction files under `legacy/repair-uploads/`; the obsolete workflows are no longer active.
- Retained `.github/workflows/ci.yml` as the active Engine validation workflow.
- Kept the original license and unrelated source files.

## Verified locally

Python 3.13: 24 tests passed. Godot 4.5.1: fresh editor import plus 51 runtime checks passed (23 smoke, 24 mission/navigation, 4 full live-combat playthrough). This verifies the single-player prototype, not multiplayer, production readiness or physical-device mobile certification.

No remote commit, push, permission change, or Git-history rewrite was performed. The previously exposed credential still requires owner revocation; no token was used or tested.

## Uploading this repair

Use the companion `github-ready-repair.zip` package and its `START_HERE.txt`. It contains a patch for this exact base revision and a complete corrected source ZIP. Applying the patch with Git handles path corrections and removal of duplicate files in one operation. Uploading a source ZIP through GitHub's normal file uploader does not apply a patch, unpack ZIPs, or remove retired paths.

Older update helpers and instructions in this repository target earlier commits. For this repair, use the current companion package, not the older `tools/apply_update.py` or archived one-time workflows. If the remote source changed after this reviewed commit, stop and merge/review rather than resetting, force-pushing or blindly overwriting newer work.
