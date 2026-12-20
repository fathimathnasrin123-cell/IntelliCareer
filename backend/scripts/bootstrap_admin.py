r"""Secure CLI script to bootstrap the initial IntelliCareer Administrator account.

Usage (PowerShell from project root):
    $env:FIREBASE_CREDENTIALS_PATH="C:\path\to\serviceAccountKey.json"
    python backend/scripts/bootstrap_admin.py --name "Admin Name" --email admin@example.com

Usage (PowerShell from backend directory):
    $env:FIREBASE_CREDENTIALS_PATH="C:\path\to\serviceAccountKey.json"
    python -m scripts.bootstrap_admin --name "Admin Name" --email admin@example.com
"""

from __future__ import annotations

import argparse
import getpass
import os
import sys
from pathlib import Path

from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config import get_settings
from app.firebase_service import FirebaseService, FirebaseServiceError
from app.models import ProvisionUserRequest, UserRole


def _has_configured_credentials() -> bool:
    settings = get_settings()
    return bool(
        settings.firebase_credentials_path
        or os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "").strip()
    )


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Provision the initial approved IntelliCareer Administrator account."
    )
    parser.add_argument("--name", required=True, help="Administrator full name")
    parser.add_argument("--email", required=True, help="Administrator email address")
    parser.add_argument(
        "--password",
        required=False,
        help="Password (if omitted, prompts securely without echoing)",
    )
    args = parser.parse_args()

    if not _has_configured_credentials():
        print(
            "Error: Firebase Admin credentials are not configured.\n"
            "Set FIREBASE_CREDENTIALS_PATH (or GOOGLE_APPLICATION_CREDENTIALS) to your "
            "Firebase service account JSON file, or configure it in backend/.env.\n"
            "PowerShell example:\n"
            '  $env:FIREBASE_CREDENTIALS_PATH="C:\\path\\to\\serviceAccountKey.json"',
            file=sys.stderr,
        )
        return 1

    settings = get_settings()
    service = FirebaseService(settings)
    try:
        service.ensure_initialized()
    except FirebaseServiceError as exc:
        print(f"Error: {exc.message}", file=sys.stderr)
        return 1

    if args.password is not None:
        password = args.password
    else:
        password = getpass.getpass("Administrator password: ")
        confirm = getpass.getpass("Confirm administrator password: ")
        if password != confirm:
            print("Error: Passwords do not match.", file=sys.stderr)
            return 1

    try:
        payload = ProvisionUserRequest(
            name=args.name.strip(),
            email=args.email.strip(),
            password=password,
            role=UserRole.ADMINISTRATOR,
        )
    except ValidationError as exc:
        print("Error: Invalid Administrator details:", file=sys.stderr)
        for err in exc.errors():
            field = ".".join(str(loc) for loc in err.get("loc", ())) or "input"
            print(f"  - {field}: {err.get('msg', 'Invalid value')}", file=sys.stderr)
        return 1

    try:
        profile, created = service.bootstrap_initial_admin(payload)
    except FirebaseServiceError as exc:
        print(f"Error: {exc.message}", file=sys.stderr)
        return 1

    if created:
        print(
            f"Provisioned approved administrator UID={profile['uid']} email={profile['email']}"
        )
    else:
        print(
            f"Approved administrator already exists UID={profile['uid']} email={profile['email']}. "
            "No duplicate account was created (custom claims verified)."
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
