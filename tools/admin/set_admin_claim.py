"""Grant or revoke the Firebase custom claim used by SmartWear product rules."""

import argparse
import os
import sys
from pathlib import Path

try:
    import firebase_admin
    from firebase_admin import auth
except ImportError:
    sys.exit(
        "firebase-admin is required. Install it in a trusted admin environment with "
        "`python -m pip install firebase-admin`."
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Grant or revoke the admin custom claim for an existing user."
    )
    parser.add_argument("--email", required=True, help="Existing Firebase Auth email")
    parser.add_argument(
        "--project-id",
        default=os.environ.get("GOOGLE_CLOUD_PROJECT")
        or os.environ.get("GCLOUD_PROJECT"),
        help=(
            "Firebase project ID. Defaults to GOOGLE_CLOUD_PROJECT or GCLOUD_PROJECT."
        ),
    )
    parser.add_argument(
        "--revoke",
        action="store_true",
        help="Remove the admin claim instead of granting it",
    )
    args = parser.parse_args()

    credential_path = os.environ.get("GOOGLE_APPLICATION_CREDENTIALS")
    if not credential_path:
        sys.exit(
            "Set GOOGLE_APPLICATION_CREDENTIALS to a protected service-account file "
            "outside the repository."
        )
    if not Path(credential_path).expanduser().is_file():
        sys.exit(
            "The file set in GOOGLE_APPLICATION_CREDENTIALS does not exist. Set it "
            "to the full path of the Firebase Admin SDK service-account JSON file. "
            "Do not use the Android google-services.json file."
        )
    if not args.project_id:
        sys.exit(
            "Firebase project ID is missing. Pass --project-id <PROJECT_ID> or set "
            "GOOGLE_CLOUD_PROJECT. For this app, use --project-id smartwear-d906d."
        )

    firebase_admin.initialize_app(options={"projectId": args.project_id})
    user = auth.get_user_by_email(args.email)
    claims = user.custom_claims or {}
    if args.revoke:
        claims.pop("admin", None)
    else:
        claims["admin"] = True
    auth.set_custom_user_claims(user.uid, claims)
    action = "Revoked admin access for" if args.revoke else "Granted admin access to"
    print(f"{action} {user.email} (uid: {user.uid}).")
    print("The user must refresh their Firebase ID token before access changes apply.")


if __name__ == "__main__":
    main()
