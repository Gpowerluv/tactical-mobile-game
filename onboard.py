"""Explicit collaborator invitation tool. Never runs on import or during setup.

Set GITHUB_TOKEN to a least-privilege credential outside the repository.
The previously committed credential must be revoked by its owner.
"""
import argparse
import json
import os
import re
import urllib.request


def onboard_developer(applicant_username, *, confirm=False):
    if not confirm:
        raise ValueError("Explicit confirmation is required to grant repository write access")
    if not re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?", applicant_username):
        raise ValueError("Invalid GitHub username")
    token = os.environ.get("GITHUB_TOKEN")
    if not token:
        raise ValueError("Set GITHUB_TOKEN outside source control first")
    url = f"https://api.github.com/repos/Gpowerluv/tactical-mobile-game/collaborators/{applicant_username}"
    request = urllib.request.Request(
        url, data=json.dumps({"permission": "push"}).encode(), method="PUT",
        headers={"Authorization": f"Bearer {token}", "Accept": "application/vnd.github+json",
                 "X-GitHub-Api-Version": "2022-11-28", "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.status


def main():
    parser = argparse.ArgumentParser(description="Explicitly grant a collaborator write access")
    parser.add_argument("username")
    parser.add_argument("--confirm-grant-write", action="store_true")
    args = parser.parse_args()
    if not args.confirm_grant_write:
        parser.error("--confirm-grant-write is required")
    try:
        print("GitHub response:", onboard_developer(args.username, confirm=True))
    except (ValueError, OSError):
        parser.exit(1, "Invitation failed; check the username, credential, and repository access.\n")


if __name__ == "__main__":
    main()
