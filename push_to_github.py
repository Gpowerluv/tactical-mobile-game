"""Optional ordinary push helper. No force-push and no actions at import time."""
import argparse
import subprocess


def main():
    parser = argparse.ArgumentParser(description="Push the current branch after explicit confirmation")
    parser.add_argument("--confirm-push", action="store_true")
    args = parser.parse_args()
    if not args.confirm_push:
        parser.error("--confirm-push is required; review git status and diff first")
    subprocess.run(["git", "push"], check=True)


if __name__ == "__main__":
    main()
