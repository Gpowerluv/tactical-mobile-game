"""Apply the reviewed source update to an unchanged base checkout.

Default is a dry run. Never commits, pushes, resets, authenticates, or grants access.
The outer update bundle supplies this script, manifest.json, engine-fixes.patch,
and tactical-mobile-game-source.zip. Keep that bundle OUTSIDE the checkout.
"""
import argparse
import ast
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

BASE_COMMIT = "261cc9fbae9db04a8fb4b8ffd2fb76ff9925a86f"
ARTIFACTS = ("engine-fixes.patch", "tactical-mobile-game-source.zip")


def git(checkout, *args):
    result = subprocess.run(
        ["git", "-C", str(checkout), *args], check=False,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    if result.returncode:
        raise ValueError("Git check failed. No forced recovery was attempted; inspect your checkout.")
    return result.stdout.strip()


def read_bundle(bundle):
    manifest = json.loads((bundle / "manifest.json").read_text(encoding="utf-8"))
    if manifest.get("base_commit") != BASE_COMMIT:
        raise ValueError("Unexpected base revision in manifest")
    for name in ARTIFACTS:
        actual = hashlib.sha256((bundle / name).read_bytes()).hexdigest()
        if manifest.get("sha256", {}).get(name) != actual:
            raise ValueError("Bundle integrity check failed for " + name)
    with zipfile.ZipFile(bundle / ARTIFACTS[1]) as archive:
        onboarding = archive.read("tactical-mobile-game/onboard.py")
    ast.parse(onboarding.decode("utf-8"))
    return onboarding


def apply_bundle(checkout, bundle, *, apply=False):
    checkout = Path(checkout).resolve()
    bundle = Path(bundle).resolve()
    onboarding = read_bundle(bundle)
    actual_root = Path(git(checkout, "rev-parse", "--show-toplevel")).resolve()
    if checkout != actual_root:
        raise ValueError("Point to the repository root, not a subfolder")
    if git(checkout, "rev-parse", "HEAD") != BASE_COMMIT:
        raise ValueError("Checkout is not at the reviewed base commit. Do not overwrite newer work; merge manually.")
    if git(checkout, "status", "--porcelain"):
        raise ValueError("Checkout is not clean. Commit/stash your own work and keep this bundle outside the checkout.")
    branch = git(checkout, "branch", "--show-current")
    if not branch or branch in {"main", "master"}:
        raise ValueError("Create a feature branch first: git switch -c fix/playable-godot-engine")
    patch = bundle / ARTIFACTS[0]
    git(checkout, "apply", "--check", str(patch))
    if not apply:
        return "Dry run passed. Use --apply to update local files. Nothing was changed."
    git(checkout, "apply", str(patch))
    # The text diff excludes onboarding to avoid redistributing the former secret.
    # Replace it separately from the corrected archive; never print its old contents.
    try:
        (checkout / "onboard.py").write_bytes(onboarding)
    except OSError as exc:
        raise ValueError("Engine patch applied, but onboard.py replacement failed. Inspect git status and replace it from the source ZIP before committing.") from exc
    return "Local files updated. Review/test, commit, and push your feature branch yourself. No commit or push was performed."


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", help="Path to a clean checkout at the reviewed base commit")
    parser.add_argument("--bundle-dir", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--apply", action="store_true", help="Actually update local files; default is check-only")
    args = parser.parse_args(argv)
    try:
        print(apply_bundle(args.checkout, args.bundle_dir, apply=args.apply))
    except (ValueError, OSError, KeyError, SyntaxError, zipfile.BadZipFile):
        # No credential/file contents are included in error output.
        print("Update stopped. Check base revision, branch, clean status, bundle files and checksums. If this followed an apply attempt, inspect git status; no reset was performed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
