#!/usr/bin/env python3
"""Render a prospective import block to stdout without reading or changing State."""
import argparse
import json
from pathlib import Path
import re

NAME = re.compile(r"[A-Za-z][A-Za-z0-9_-]*")
INDEX = r'(?:\[(?:0|[1-9][0-9]*|"[A-Za-z0-9_.@-]+")\])?'
LABEL = rf"{NAME.pattern}{INDEX}"
IAM_ADDRESS = re.compile(rf"(?:module\.{LABEL}\.)*volcenginecc_iam_user\.{LABEL}")
USERNAME = re.compile(r"[A-Za-z0-9_.@-]{1,64}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", action="store_true", required=True)
    parser.add_argument("--strategy", choices=["attach_existing"], required=True)
    parser.add_argument("--ownership", choices=["unmanaged", "current", "other", "unknown"], required=True)
    parser.add_argument("--user-name", required=True)
    parser.add_argument("--verified-user-name", required=True,
                        help="UserName returned by the caller's account and audit identity verification")
    parser.add_argument("--import-id", required=True, help="Verified Provider ID, identical to UserName")
    parser.add_argument("--address", required=True, help="Verified IAM User resource address in the future root")
    parser.add_argument("--verified-address", required=True, help="Address from the caller's reviewed root configuration")
    args = parser.parse_args()
    if not USERNAME.fullmatch(args.user_name) or args.user_name != args.verified_user_name:
        parser.error("UserName must match the account and audit identity mapping")
    if args.import_id != args.user_name:
        parser.error("Provider import ID must equal the verified UserName")
    if not IAM_ADDRESS.fullmatch(args.address) or args.address != args.verified_address:
        parser.error("Address must be the verified volcenginecc_iam_user address")
    if args.ownership in {"other", "unknown"}:
        parser.error("State ownership conflict or unknown ownership; stop")
    if args.ownership == "current":
        return
    template = Path(__file__).resolve().parents[1] / "examples/complete/import-user.hcl.tmpl"
    print("# PREVIEW ONLY: provider-blocked; do not load as active Terraform configuration.")
    print(template.read_text().replace("__IAM_USER_ADDRESS__", args.address)
          .replace("__IAM_USER_NAME__", json.dumps(args.import_id)), end="")


if __name__ == "__main__":
    main()
