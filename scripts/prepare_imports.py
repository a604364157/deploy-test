#!/usr/bin/env python3
"""Prepare literal Terraform imports and inspect saved-plan JSON; no cloud calls."""
import argparse
import json
import re
from pathlib import Path

TYPE = "volcenginecc_iam_accesskey"
PREFIX = f"module.remediation.{TYPE}.existing["
LOCK = "module.remediation.terraform_data.identity"
ROOT_PREFIX = f"{TYPE}.existing["
ROOT_LOCK = "terraform_data.identity"
ID = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]*")
READ_METADATA = {"created_time", "updated_time", "last_login_date", "request_time"}


def need(ok, message):
    if not ok:
        raise ValueError(message)


def address(key, root=False):
    return (ROOT_PREFIX if root else PREFIX) + json.dumps(key) + "]"


def normalize(values):
    if "target_access_key_id" not in values:
        return values
    fixed = {"principal_type": "account", "management_mode": "adopt",
             "target_access_key_ids": [values["target_access_key_id"]]}
    need(not (set(values) & set(fixed)) and values.get("user_name") is None
         and values.get("remediation_strategy", "disable") == "disable",
         "The basic root uses one primary-account key and fixed adopt mode.")
    return {**values, **fixed}


def prepare(values, inventory, root=False):
    need(values.get("remediation_strategy", "disable") == "disable", "Only disable is allowed.")
    principal = values.get("principal_type")
    need(principal in ("account", "user"), "Invalid principal_type.")
    user_name = values.get("user_name")
    if principal == "user":
        need(isinstance(user_name, str) and user_name and user_name.strip() == user_name, "Missing or invalid user_name.")
    else:
        need(user_name is None, "Account must not pass user_name.")
    threshold = values.get("unused_days")
    need(type(threshold) is int and threshold > 0, "Invalid unused_days.")
    keys = values.get("target_access_key_ids")
    need(isinstance(keys, list) and keys and all(isinstance(k, str) and ID.fullmatch(k) for k in keys),
         "Provide valid existing AK IDs.")
    need(len(set(keys)) == len(keys), "Duplicate target AK IDs.")
    stack = inventory.get("stack_id")
    identity = {f: values.get(f) for f in ("principal_type", "account_id", "target_resource_id")}
    if principal == "user":
        identity["user_name"] = user_name
    need(all(isinstance(v, str) and v.strip() for v in [stack, *identity.values()]), "Missing identity or stack.")
    need(inventory.get("identity") == identity and inventory.get("ownership_complete") is True,
         "Inventory does not verify the identity and complete State ownership.")
    execution = inventory.get("execution") or {}
    executor = execution.get("access_key_id")
    need(execution.get("principal_type") == "account" and execution.get("account_id") == identity["account_id"]
         and isinstance(executor, str) and ID.fullmatch(executor) and executor not in keys
         and execution.get("create_delete_denied") is True,
         "Verify a separate primary-account execution credential and effective create/delete denial.")
    mode = values.get("management_mode")
    need(mode in ("adopt", "current_state"), "Invalid management_mode.")
    bindings = inventory.get("state_bindings")
    records = inventory.get("access_keys")
    need(isinstance(bindings, list) and isinstance(records, dict), "Missing verified key and State inventory.")
    existing = set()
    for item in bindings:
        ak, owner, addr = (item.get(k) for k in ("access_key_id", "stack_id", "address"))
        need(all(isinstance(v, str) and v.strip() for v in (ak, owner, addr)), "Invalid State binding.")
        if owner == stack and addr.startswith((PREFIX, ROOT_PREFIX)):
            need(ak in keys and addr == address(ak, root), "Target removed or existing address does not match; hand off State first.")
        if ak in keys:
            need(owner == stack and addr == address(ak, root) and ak not in existing, "Ownership conflict or duplicate binding.")
            existing.add(ak)
    for key in keys:
        row = records.get(key) or {}
        need(all(row.get(f) == v for f, v in identity.items())
             and row.get("access_key_id") == key and row.get("exists") is True
             and row.get("status") in ("active", "inactive"), "Missing key or identity/status mismatch.")
        need(row.get("approved_idle_target") is True or
             (key in existing and row["status"] == "inactive"), "Key lacks current idle-remediation approval.")
    unbound = set(keys) - existing
    need(mode != "current_state" or not unbound, "Current State is missing a requested AK.")
    imports = values.get("import_ids", {})
    need(isinstance(imports, dict) and imports == {k: k for k in unbound},
         "import_ids must map only the unbound target IDs to their identical Provider IDs.")
    return {address(k, root): k for k in sorted(unbound)}


def render(imports):
    return "\n".join(f"import {{\n  to = {addr}\n  id = {json.dumps(key)}\n}}\n" for addr, key in imports.items())


def check(values, inventory, plan, root=False):
    expected_imports = prepare(values, inventory, root)
    need(plan.get("terraform_version") == "1.5.7" and not plan.get("errored")
         and not plan.get("resource_drift"), "Refuse errored, drifted, or wrong-version plans.")
    keys = {address(k, root): k for k in values["target_access_key_ids"]}
    lock = ROOT_LOCK if root else LOCK
    changes = plan.get("resource_changes")
    need(isinstance(changes, list), "Missing saved plan resource changes.")
    seen = set()
    for item in changes:
        addr, change = item.get("address"), item.get("change") or {}
        actions = change.get("actions")
        need(addr not in seen and item.get("mode") == "managed", "Unexpected plan record.")
        seen.add(addr)
        if addr == lock:
            need(item.get("type") == "terraform_data" and actions in (["create"], ["no-op"])
                 and not change.get("importing") and (change.get("after") or {}).get("input") == inventory["identity"]
                 and (actions == ["create"] or (change.get("before") or {}).get("input") == inventory["identity"]),
                 "Only the local identity lock may be created.")
            continue
        need(addr in keys and item.get("type") == TYPE
             and item.get("provider_name") == "registry.terraform.io/volcengine/volcenginecc"
             and actions in (["update"], ["no-op"]), "Only import, status update or no-op is allowed for selected AKs.")
        key = keys[addr]
        before, after = change.get("before") or {}, change.get("after") or {}
        unknown = change.get("after_unknown") or {}
        need(before.get("secret_access_key") is None and after.get("secret_access_key") is None
             and not unknown.get("secret_access_key"), "Saved plan contains a secret or cannot rule out secret generation.")
        need(change.get("importing") == ({"id": key} if addr in expected_imports else None),
             "Saved plan import ID or address does not match.")
        need(all(before.get(f) == after.get(f) == key and not unknown.get(f) for f in ("id", "access_key_id"))
             and before.get("status") == inventory["access_keys"][key]["status"]
             and after.get("status") == "inactive" and not unknown.get("status"),
             "Saved plan must retain the same AK and set status to inactive.")
        if values["principal_type"] == "user":
            need(before.get("user_name") == after.get("user_name") == values["user_name"]
                 and not unknown.get("user_name"), "Saved plan must verify the expected user_name before and after.")
        need(not any(before.get(f) != after.get(f) or unknown.get(f)
                     for f in (set(before) | set(after) | set(unknown)) - READ_METADATA - {"status"}),
             "Saved plan changes an unrelated access key attribute.")
    need(set(keys) <= seen and lock in seen, "Saved plan is missing target instances or its identity lock.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("render", "check-plan"))
    parser.add_argument("inputs", type=Path)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--plan-json", type=Path)
    parser.add_argument("--root", action="store_true", help="Use direct repository-root Terraform resource addresses.")
    args = parser.parse_args()
    try:
        values = normalize(json.loads(args.inputs.read_text()))
        inventory = json.loads(args.inventory.read_text())
        if args.operation == "check-plan":
            need(args.plan_json is not None and args.out is None, "Use --plan-json for check-plan.")
            check(values, inventory, json.loads(args.plan_json.read_text()), args.root)
            print("Saved plan passed the existing-key gate.")
        else:
            need(args.plan_json is None, "Use --out or stdout for render.")
            blocks = render(prepare(values, inventory, args.root))
            if args.out is not None:
                need(args.out.name == "imports.tf", "Output must be caller-root imports.tf.")
                with args.out.open("x", encoding="utf-8") as out:
                    out.write(blocks)
            else:
                print(blocks, end="")
    except (ValueError, OSError, KeyError, TypeError, AttributeError) as exc:
        parser.exit(2, f"{exc}\n")


if __name__ == "__main__":
    main()
