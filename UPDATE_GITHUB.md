# How to update the GitHub repository

Repository: https://github.com/Gpowerluv/tactical-mobile-game

**The files supplied here are local deliverables. Nothing has been pushed to GitHub.** Prefer a feature branch and pull request. Do not force-push.

## First: revoke the exposed credential

A credential-shaped value was present in the original `onboard.py`. Revoke it in your GitHub account's developer settings and review security activity. Never reuse it for this upload. Corrected source removes it; existing Git history is not rewritten by this update. Authenticate using GitHub Desktop, Git Credential Manager, GitHub CLI's browser sign-in, or your own SSH setup. Do not paste credentials into source files, commands, issue text, or this conversation.

## Download contents

The outer `tactical-mobile-game-update-kit.zip` contains:

- `tactical-mobile-game-source.zip`: complete runnable Godot project, no Git history.
- `engine-fixes.patch`: repository changes **except `onboard.py`**, intentionally excluded so its old secret is not repeated in a diff.
- `apply_update.py`: dry-run-first update helper. It applies the patch and separately replaces onboarding with the safe copy in the source ZIP.
- `manifest.json`: expected base revision and artifact SHA-256 checksums.
- `UPDATE_GITHUB.md`: this guide.

Extract the update kit **outside** your repository checkout. Do not upload the outer kit, patch, or ZIP as a replacement for the source tree. Upload/commit the actual project files.

The automatic helper requires a clean checkout at reviewed base commit:

```text
261cc9fbae9db04a8fb4b8ffd2fb76ff9925a86f
```

It stops rather than overwriting a different revision or uncommitted work. If you already applied the earlier prototype fixes or made newer changes, review and merge the new source manually in a separate branch; do not reset or overwrite your work to satisfy the tool.

## Option 1 — Git command line (recommended)

Requires Git and Python 3.10+. Replace `/path/to/update-kit` with the folder where you extracted the outer kit. Windows users can use `py` in place of `python` and quoted Windows paths.

```sh
git clone https://github.com/Gpowerluv/tactical-mobile-game.git
cd tactical-mobile-game
git switch -c fix/playable-godot-engine

# Dry run: no file changes.
python /path/to/update-kit/apply_update.py .

# Apply only after a successful dry run.
python /path/to/update-kit/apply_update.py . --apply

# Review and validate.
git status --short
python update_repo.py
python tests/run_tests.py
```

Run the Godot tests if Godot 4.5.1 is installed and `godot` is on PATH:

```sh
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/godot_smoke.gd
godot --headless --path . --script res://tests/godot_mission.gd
godot --headless --path . --audio-driver Dummy --script res://tests/godot_playthrough.gd
```

Then review the changed files. The old onboarding file contains the formerly exposed value, so avoid publishing an unredacted diff of its deletion. The helper never prints it.

```sh
git add -A
git diff --cached --stat
git commit -m "Make Godot engine playable with navigation, combat and mission tests"
git push -u origin fix/playable-godot-engine
```

Open the repository in your browser. Create a pull request from `fix/playable-godot-engine` into `main`. Wait for **Engine validation** in Actions to pass, review, and merge. If workflows are restricted on the account, resolve that with your normal repository administration process; the code does not change settings.

Optional GitHub CLI after your own browser authentication:

```sh
gh pr create --base main --head fix/playable-godot-engine --title "Playable Godot tactical prototype" --body "Adds cover-aware A* routing, enemy response, intel extraction, persistence and regression tests."
```

If pushing workflow changes is rejected, use an appropriately authorized sign-in for `.github/workflows/ci.yml`; do not remove tests or reuse the exposed credential to bypass that error.

## Option 2 — GitHub Desktop

1. Sign in to GitHub Desktop yourself.
2. Clone `Gpowerluv/tactical-mobile-game`.
3. Create and switch to `fix/playable-godot-engine`.
4. Open a terminal in that checkout and run the dry-run/application commands from Option 1. This handles filename moves and invisible-character filenames accurately.
5. Run tests, or at minimum import `project.godot` and exercise the mission. Do not claim tests passed if you have not run them.
6. Review the Changes list. Commit with a descriptive message.
7. Publish/push the branch and create a pull request into `main`.
8. Wait for Actions, then review and merge.

If you do not have Python, you can manually copy the corrected source files into the checkout and perform the retire/rename list below, then use Desktop for the commit. Do not replace the checkout's `.git` folder. A simple overlay alone is insufficient because it leaves old, misnamed files behind.

## Option 3 — GitHub website only (possible, more error-prone)

1. In the repository, create a new branch such as `fix/playable-godot-engine`.
2. Extract `tactical-mobile-game-source.zip`. Open the inner **`tactical-mobile-game`** folder.
3. Use **Add file → Upload files** on your new branch. Upload the **contents of that inner folder**, not the enclosing folder or ZIP. `project.godot` must end up at repository root.
4. Make sure `.github/workflows/ci.yml` and `.gitignore` are included; operating-system file pickers sometimes hide dot-prefixed entries. Use the web editor to create/replace those files if necessary.
5. Replace `onboard.py` with the safe supplied version. Never paste the former token into a commit message.
6. Remove the retired originals below **only after their corrected counterparts have been uploaded**. This is repository cleanup, not a Git-history purge. Filenames ending with an invisible character can be difficult to distinguish; use Git/Desktop instead if uncertain.
7. Open a pull request into `main`, check Actions, and merge only after review.

The website route does not run Godot on your computer; Actions should perform automated tests after upload. A successful Actions run does not substitute for device testing.

### Retired paths to migrate

`\u2060` below means an actual invisible U+2060 WORD JOINER at the end of the filename, not the six printed escape characters.

| Old path | Corrected counterpart |
|---|---|
| `CODE_OF_CONDUCT.md\u2060` | `CODE_OF_CONDUCT.md` |
| `SECURITY.md\u2060` | `SECURITY.md` |
| `requirements.txt\u2060` | `requirements.txt` |
| `systems/ballistics.py\u2060` | `systems/ballistics.py` |
| `scripts/player/TacticalHUDView.cs\u2060` | `legacy/unity/TacticalHUDView.cs.txt` |
| `scripts/player/SaveManager.cs` | `legacy/unity/SaveManager.cs.txt` |
| `scripts/player/SquadAIController.cs` | `legacy/unity/SquadAIController.cs.txt` |
| `scripts/player/StanceController.cs` | `legacy/unity/StanceController.cs.txt` |
| `scripts/player/TacticalAssetManager.cs` | `legacy/unity/TacticalAssetManager.cs.txt` |
| `scripts/player/TacticalAudioManager.cs` | `legacy/unity/TacticalAudioManager.cs.txt` |
| `audioPool` | `legacy/audio_pool_godot3.txt` |

All active runtime replacements are in `scripts/engine/`; the old Unity code is retained as noncompiled reference text. Existing regular files such as `onboard.py`, README, scene files, and CI are overwritten with their corrected versions, not kept alongside duplicates.

## After merging

- Verify the default branch contains `project.godot` at root and the new tests.
- Check the Engine validation workflow runs and passes on that branch.
- Import a fresh source download in Godot and play through the mission.
- If desired, create a source release/tag only after those checks. Add mobile packages only after actual export, signing, and hardware testing.
- Handle any old-token history cleanup as a separately coordinated security task after revocation. This update deliberately does not rewrite history.
