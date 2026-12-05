# Delivery summary — playable Godot prototype

Prepared 2026-12-05 against upstream commit `261cc9fbae9db04a8fb4b8ffd2fb76ff9925a86f`.

## Completion scope

The single-player prototype now has a complete loop: select/control a squad, route around cover, fight sentries, retrieve intel, return all survivors to extraction, and win or lose. It supports pause/resume, replay and validated local mission saves. This is not a claim that multiplayer, a production general-purpose engine, store deployment, or physical mobile-device certification is finished.

## Implemented and repaired

- Godot 4.5.1 Standard entry project and procedural 3D mission.
- Reusable unit scene, health/selection, movement/hold/two-wave bounding orders.
- Cover-aware A* grid paths with inflated obstacles, no diagonal corner cutting, destination clamping/snapping, basic separation and stalled-unit timeout.
- Sentry detection/pursuit/return fire, friendly auto-fire, line-of-sight hitscan combat, cooldowns, tracers and generated audio.
- Intel objective, surviving-squad extraction, victory/defeat, pause/resume and restart.
- Versioned local save/load of unit position/health and mission intel state; atomic save replacement and validation before mutation.
- Unity references preserved as noncompiled text under `legacy/unity/`.
- Invisible filename suffixes removed; Python imports, syntax, tests, inventory validation, 3D cover selection and cache handling repaired.
- Safe import behavior for utilities; no implicit onboarding, push, force-push, or cleanup/deletion on import.
- Old credential-shaped value removed from corrected onboarding source; optional administration requires an external credential and explicit confirmation.
- Updated README, CI, security warning and GitHub update guide.
- Dry-run-first update helper with checksum, branch, clean-checkout and base-revision guards; no authentication, commit or push.

## Tests and limits

The completed suite contains **24 Python tests** and **51 Godot checks across three runtime suites** (23 smoke, 24 mission/navigation, 4 live-combat playthrough). Local baseline: Python 3.13 and Godot 4.5.1. CI definitions also target Python 3.10; a remote Actions run is not claimed before upload.

Godot checks include physical routing around an obstacle, enemy damage and pursuit, pause, malformed saves, mission metadata, objective pickup, victory/defeat and a full mission completed through normal movement/combat without teleporting or modifying health. The scene is also rendered under Xvfb/Mesa software OpenGL. Tests are functional checks, not a comprehensive security audit or a hardware performance certification.

Grid navigation is static and crowd separation is basic; congestion may require a repeated order. Enemy behavior is simple. Inventory/vehicle data and networking modules remain clearly marked reference/prototype work, not implemented runtime features. No Android/iOS binaries, SDKs, templates, signing credentials or device-test claims are included.

## Files and GitHub updates

- `tactical-mobile-game-complete.zip`: full source, importable directly in Godot.
- `tactical-mobile-game-update-kit.zip`: source ZIP, safe patch, updater, checksums and guide.
- See `UPDATE_GITHUB.md` for Git, GitHub Desktop and browser workflows.

The patch intentionally excludes `onboard.py` so the old token does not appear in a deleted-line diff. The updater separately installs its corrected copy from the source ZIP. Applying only the patch without that replacement is incomplete.

**Revoke the exposed token yourself in GitHub settings.** No credential was used or tested. This source update does not revoke tokens or purge upstream history. Old clones/commits may retain the credential.

The changes are local on branch `fix/runnable-godot-engine`. No commit or push to the public repository, history rewrite, or permission change was performed by this session. Original proprietary license retained unchanged.
