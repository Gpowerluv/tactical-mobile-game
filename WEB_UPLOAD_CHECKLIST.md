# GitHub website upload checklist

This archive contains the latest tested SINGLE-PLAYER Godot prototype source.
GitHub does not unpack ZIP files. Extract this archive on your device first.

## Upload
1. Open https://github.com/Gpowerluv/tactical-mobile-game and sign in yourself.
2. Create a new branch named web/playable-godot-engine from main.
3. Extract github-web-upload.zip into an empty folder.
4. On that branch choose Add file > Upload files.
5. Drag the EXTRACTED FILES AND FOLDERS into the uploader, not the ZIP and not the enclosing extraction folder. project.godot must be at repository root.
6. Include hidden entries .github and .gitignore. Enable Show hidden files in your device's file manager. If those are not uploaded, create/update .github/workflows/ci.yml and .gitignore with the web editor using the supplied contents.
7. Commit to the new branch, not main.
8. Perform the retired-file cleanup below on the same branch. A web upload overwrites matching filenames but does NOT remove retired files automatically.
9. Open a pull request into main. Check the Engine validation workflow under Actions. Merge after reviewing and passing checks.

## Retired files
Only remove these old repository paths AFTER their corrected counterparts are uploaded. Do not remove the legacy replacements or current GDScript runtime.

\u2060 below represents an actual invisible WORD JOINER at the end of a filename, not six literal characters. Open the old file from the repository tree to act on the correct path; the corrected plain filenames must remain.

Old path -> replacement:
- CODE_OF_CONDUCT.md\u2060 -> CODE_OF_CONDUCT.md
- SECURITY.md\u2060 -> SECURITY.md
- requirements.txt\u2060 -> requirements.txt
- systems/ballistics.py\u2060 -> systems/ballistics.py
- scripts/player/TacticalHUDView.cs\u2060 -> legacy/unity/TacticalHUDView.cs.txt
- scripts/player/SaveManager.cs -> legacy/unity/SaveManager.cs.txt
- scripts/player/SquadAIController.cs -> legacy/unity/SquadAIController.cs.txt
- scripts/player/StanceController.cs -> legacy/unity/StanceController.cs.txt
- scripts/player/TacticalAssetManager.cs -> legacy/unity/TacticalAssetManager.cs.txt
- scripts/player/TacticalAudioManager.cs -> legacy/unity/TacticalAudioManager.cs.txt
- audioPool -> legacy/audio_pool_godot3.txt

The supplied onboard.py MUST replace the original file. Revoke the formerly exposed token in GitHub settings. This upload cannot revoke credentials or purge old commits. Do not put the old token into commit messages or source.

## Verify
- Root contains project.godot, README.md, scenes/, scripts/, tests/, and .github/workflows/ci.yml.
- Do not create an extra tactical-mobile-game/ folder inside the repository.
- Import project.godot into Godot 4.5.1 Standard and press F5 to play.
- Local release validation: 24 Python tests and 51 Godot checks passed, including a live-combat mission playthrough. Remote Actions must run after your upload; no remote pass is claimed yet.

## Scope
Implemented: cover-aware A* routing, squad orders, enemy pursuit/return fire, intel retrieval, surviving-squad extraction, victory/defeat, pause/replay, audio, validated save/load, and tests.
Not implemented/certified: multiplayer, production-scale systems/assets, inventory/vehicle gameplay, signed mobile packages or physical Android/iOS device validation. This is not a finished commercial game.

See README.md, REPAIR_NOTES.md and UPDATE_GITHUB.md for full details. No repository settings, sharing, credentials, or permissions are changed by extracting this archive. No remote push has been performed.
