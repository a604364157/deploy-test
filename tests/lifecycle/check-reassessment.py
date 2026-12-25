#!/usr/bin/env python3
"""Check a captured Config item against the original, pinned Rego."""
import hashlib
import json
import subprocess
import sys
from datetime import datetime
from pathlib import Path

REGO_SHA256 = "9b13727e2044bfb5fcb450aeaf229b8353c25fb25b88125fc6266d5ee71389db"
# Unicode White_Space, as used by OPA trim_space (Go strings.TrimSpace).
WHITE_SPACE = " \t\n\v\f\r\u0085\u00a0\u1680\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u2028\u2029\u202f\u205f\u3000"


def timestamp(value):
    result = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if result.utcoffset() is None:
        raise ValueError("timestamps must specify a timezone")
    return result


def check(input_path, rego_path, target_id, ids_path, binding_completed_at):
    if hashlib.sha256(Path(rego_path).read_bytes()).hexdigest() != REGO_SHA256:
        raise ValueError("Rego differs from the original requirement snapshot")
    item = json.loads(Path(input_path).read_text())["ConfigurationItem"]
    source_ids = [item[field] for field in ("ResourceId", "ResourceIdentifier") if item.get(field)]
    if item.get("ResourceType") != "Volcengine::ECS::Instance" or source_ids == [] or any(i != target_id for i in source_ids):
        raise ValueError("Config item must be the original ECS")
    if item.get("IsDeleted") is True or timestamp(item["ConfigurationCaptureTime"]) <= timestamp(binding_completed_at):
        raise ValueError("require a current ECS snapshot collected after binding read-back")
    relationships = item.get("Relationships")
    if not isinstance(relationships, list):
        raise ValueError("original ECS Relationships missing or invalid")
    ids = {
        relationship["ResourceIdentifier"].strip(WHITE_SPACE) for relationship in relationships
        if isinstance(relationship, dict) and relationship.get("ResourceType") == "Volcengine::VPC::EIP"
        and isinstance(relationship.get("ResourceIdentifier"), str) and relationship["ResourceIdentifier"].strip(WHITE_SPACE)
    }
    new_ids = json.loads(Path(ids_path).read_text())
    if not isinstance(new_ids, dict) or not 1 <= len(new_ids) <= 2:
        raise ValueError("expected one or two newly allocated EIP IDs")
    if any(not isinstance(i, str) or not i or i != i.strip(WHITE_SPACE) for i in new_ids.values()):
        raise ValueError("invalid new allocation ID")
    if len(ids) < 2 or len(set(new_ids.values())) != len(new_ids) or not set(new_ids.values()) <= ids:
        raise ValueError("original ECS must contain at least two distinct EIPs, including every new EIP")
    result = subprocess.check_output(
        ["opa", "eval", "--strict-builtin-errors", "--format=json",
         "--data", rego_path, "--input", input_path, "data.rules.compliant"], text=True
    )
    if json.loads(result)["result"][0]["expressions"][0]["value"] is not True:
        raise ValueError("original Rego did not return compliant=true")


if __name__ == "__main__":
    try:
        if len(sys.argv) != 6:
            raise ValueError("usage: check-reassessment.py CONFIG.json ORIGINAL.rego ORIGINAL_ECS_ID NEW_IDS.json BIND_READBACK_TIME")
        check(*sys.argv[1:])
    except (ValueError, KeyError, TypeError, AttributeError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Reassessment failed: {exc}")
    print("Original ECS relationships include all new EIPs; original rule reports compliant.")
