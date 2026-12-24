#!/usr/bin/env python3
"""Verify actual local Provider plans, and separately test import JSON with synthetic inputs."""
import copy
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys
import uuid

sys.dont_write_bytecode = True
repo, temp, tf, mirror = map(Path, sys.argv[1:])
sys.path.insert(0, str(repo / "scripts"))
from prepare_imports import TYPE, LOCK, address, check, normalize, prepare, render

copy_path = temp / "module"
shutil.copytree(repo, copy_path, ignore=shutil.ignore_patterns(
    ".git", ".terraform", ".terraform.lock.hcl", "*.tfstate*", "*.tfvars*", "*.tfplan", "*.plan.json", "imports.tf",
    ".env*", "inventory.local.json", "override.tf*", "*_override.tf*", "crash*.log"))
cli = temp / "terraform.rc"
cli.write_text('provider_installation {\n  filesystem_mirror {\n    path = ' + json.dumps(str(mirror)) + '\n  }\n}\n')
os.environ["TF_CLI_CONFIG_FILE"] = str(cli)


def terraform(directory, *args, error=None):
    proc = subprocess.run([str(tf), *args], cwd=directory, text=True, capture_output=True)
    if (error is None and proc.returncode) or (error is not None and (not proc.returncode or error not in proc.stderr)):
        raise RuntimeError(f"{directory.name}: {' '.join(args)}\n{proc.stdout}\n{proc.stderr}")
    return proc.stdout


def bad(label, call, expected):
    try:
        call()
    except ValueError as exc:
        assert expected in str(exc), (label, str(exc))
    else:
        raise AssertionError(f"Unsafe case passed: {label}")


def write_json(path, obj):
    path.write_text(json.dumps(obj))


def read_json(path):
    return json.loads(path.read_text())


def schema_for(directory):
    doc = json.loads(terraform(directory, "providers", "schema", "-json"))
    return doc["provider_schemas"]["registry.terraform.io/volcengine/volcenginecc"]["resource_schemas"][TYPE]


assert json.loads(terraform(copy_path, "version", "-json"))["terraform_version"] == "1.5.7"
terraform(copy_path, "fmt", "-check", "-recursive")
fixtures = [copy_path / f for f in ("examples/basic", "examples/complete", "tests/lifecycle")]
# Exercise the checked-out draft without downloading a module from the Registry.
for example in fixtures[:2]:
    main = example / "main.tf"
    text, count = re.subn(r'(?m)^(  source\s*= )"terraform-volcenginecc-modules/[^"]+/volcenginecc"\n'
                          r'  version\s*= "[^"]+"\n', r'\g<1>"../.."\n', main.read_text())
    assert count == 1, main
    main.write_text(text)
for directory in (copy_path, *fixtures):
    terraform(directory, "init", "-input=false", "-backend=false", "-no-color")
    terraform(directory, "validate", "-no-color")

schema = schema_for(fixtures[-1])
attrs = schema["block"]["attributes"]
assert attrs["status"]["optional"] and attrs["access_key_id"]["computed"] and attrs["user_name"]["optional"]
assert attrs["secret_access_key"]["computed"]
assert 'version = "= 0.0.83"' in (fixtures[-1] / "main.tf").read_text()
older = temp / "schema-previous"
older.mkdir()
(older / "main.tf").write_text((copy_path / "versions.tf").read_text().replace(">= 0.0.83", "= 0.0.60"))
terraform(older, "init", "-input=false", "-backend=false", "-no-color")
old = schema_for(older)["block"]["attributes"]
assert set(("access_key_id", "status", "user_name", "secret_access_key")) <= set(old)
print("PASS: fmt, init, validate (module/basic/complete/lifecycle) and real 0.0.60/0.0.83 schema comparison")

for directory in fixtures:
    var = normalize(read_json(directory / "inputs.example.json"))
    inv = read_json(directory / "inventory.example.json")
    entries = prepare(var, inv)
    assert entries == {address(k): k for k in var["target_access_key_ids"]}
    tf_import = directory / "imports.tf"
    tf_import.write_text(render(entries))
    terraform(directory, "fmt", "-check", "imports.tf")
    terraform(directory, "validate", "-no-color")
    tf_import.unlink()
print("PASS: all caller roots render and validate literal import blocks")

root_check = normalize(read_json(fixtures[0] / "inputs.example.json"))
root_check = {key: root_check[key] for key in (
    "principal_type", "account_id", "target_resource_id", "target_access_key_ids", "unused_days", "management_mode")}
write_json(copy_path / "fixture.tfvars.json", root_check)
text = terraform(copy_path, "plan", "-refresh=false", "-input=false", "-no-color",
                 "-var-file=fixture.tfvars.json", "-out=fixture.tfplan")
assert "fixture-key-a" in text and "selected_strategy" in text
root_values, root_inventory = (read_json(fixtures[0] / x) for x in ("inputs.example.json", "inventory.example.json"))
root_values = normalize(root_values)
root_imports = prepare(root_values, root_inventory, root=True)
assert root_imports == {'volcenginecc_iam_accesskey.existing["fixture-key-a"]': "fixture-key-a"}
root_plan = json.loads(terraform(copy_path, "show", "-json", "fixture.tfplan"))
bad("missing imports at repository root", lambda: check(root_values, root_inventory, root_plan, root=True), "Only import")
root_import_file = copy_path / "imports.tf"
root_import_file.write_text(render(root_imports))
terraform(copy_path, "validate", "-no-color")
root_import_file.unlink()
for example in fixtures[:2]:
    vals, inv = (read_json(example / x) for x in ("inputs.example.json", "inventory.example.json"))
    write_json(example / "fixture.tfvars.json", vals)
    terraform(example, "plan", "-refresh=false", "-input=false", "-no-color",
              "-var-file=fixture.tfvars.json", "-out=fixture.tfplan")
    saved = json.loads(terraform(example, "show", "-json", "fixture.tfplan"))
    bad("missing imports in example", lambda: check(normalize(vals), inv, saved), "Only import")
print("PASS: root plans with fixed defaults; basic and complete block plans missing imports")

root = fixtures[-1]
adopt, inv_adopt = (read_json(root / x) for x in ("inputs.example.json", "inventory.example.json"))
keys = sorted(adopt["target_access_key_ids"])
inventory = copy.deepcopy(inv_adopt)
inventory["state_bindings"] = [dict(access_key_id=k, stack_id=inventory["stack_id"], address=address(k)) for k in keys]
current = dict(adopt, management_mode="current_state", import_ids={})
assert not prepare(current, inventory)


def make_state(status, serial):
    identity = inventory["identity"]
    instance = dict(schema_version=0, attributes={"id": "fixture-lock", "input": {"value": identity,
                    "type": ["object", {k: "string" for k in identity}]},
                    "output": {"value": identity, "type": ["object", {k: "string" for k in identity}]},
                    "triggers_replace": None}, sensitive_attributes=[])
    resources = [
        dict(module="module.remediation", mode="managed", type="terraform_data", name="identity",
             provider='provider["terraform.io/builtin/terraform"]', instances=[instance]),
        dict(module="module.remediation", mode="managed", type=TYPE, name="existing",
             provider='provider["registry.terraform.io/volcengine/volcenginecc"]',
             instances=[dict(index_key=k, schema_version=schema["version"],
                             attributes={**dict.fromkeys(attrs), "id": k, "access_key_id": k, "status": status,
                                         "user_name": identity.get("user_name"),
                                         "region": "cn-beijing", "service": "iam", "request_time": "20260101T000000Z",
                                         "created_time": "2025-12-31T00:00:00Z"},
                             sensitive_attributes=[]) for k in keys]),
    ]
    outputs = {name: dict(value=value, type=kind) for name, value, kind in (
        ("selected_strategy", "disable", "string"), ("principal_type", identity["principal_type"], "string"),
        ("requested_access_key_ids", keys, ["set", "string"]), ("managed_access_key_ids", keys, ["set", "string"]))}
    write_json(root / "terraform.tfstate", dict(version=4, terraform_version="1.5.7",
               serial=serial, lineage=lineage, resources=resources, outputs=outputs))


def plan(values, error=None):
    write_json(root / "inputs.tfvars.json", values)
    stdout = terraform(root, "plan", "-refresh=false", "-input=false", "-no-color",
                       "-var-file=inputs.tfvars.json", "-out=saved.tfplan", error=error)
    return (json.loads(terraform(root, "show", "-json", "saved.tfplan")), stdout) if not error else None


lineage = str(uuid.uuid4())
make_state("active", 1)
update, _ = plan(current)
check(current, inventory, update)
for invalid in ("changed", "missing", "unknown"):
    altered = copy.deepcopy(update)
    delta = next(r["change"] for r in altered["resource_changes"] if r["type"] == TYPE)
    if invalid == "changed":
        delta["after"]["id"] = "fixture-different-key"
    elif invalid == "missing":
        del delta["after"]["id"]
    else:
        delta["after_unknown"]["id"] = True
    bad(f"invalid after.id: {invalid}", lambda: check(current, inventory, altered), "retain the same AK")
assert [rc["change"]["actions"] for rc in update["resource_changes"] if rc["type"] == TYPE] == [["update"]] * len(keys)

synthetic_import = copy.deepcopy(update)
for item in synthetic_import["resource_changes"]:
    if item["type"] == TYPE:
        item["change"]["importing"] = {"id": item["change"]["before"]["id"]}
check(adopt, inv_adopt, synthetic_import)
direct_plan = copy.deepcopy(synthetic_import)
for item in direct_plan["resource_changes"]:
    item["address"] = item["address"].removeprefix("module.remediation.")
check(adopt, inv_adopt, direct_plan, root=True)
bad("wrong plan entry point", lambda: check(adopt, inv_adopt, direct_plan), "Only import")
broken = copy.deepcopy(synthetic_import)
next(rc for rc in broken["resource_changes"] if rc["type"] == TYPE)["change"]["importing"] = {"id": "fixture-nontarget"}
bad("different import ID", lambda: check(adopt, inv_adopt, broken), "import ID")
broken = copy.deepcopy(update)
next(rc for rc in broken["resource_changes"] if rc["type"] == TYPE)["change"]["after"]["secret_access_key"] = "fixture-secret"
bad("secret in plan", lambda: check(current, inventory, broken), "contains a secret")

make_state("inactive", 2)
for key in keys:
    inventory["access_keys"][key].update(status="inactive", approved_idle_target=False)
no_op, text = plan(current)
check(current, inventory, no_op)
assert "No changes." in text
plan(dict(current, account_id="fixture-another-account"), error="cannot switch identities")
plan(dict(current, target_access_key_ids=keys[:1]), error="cannot be destroyed")
plan(dict(current, principal_type="user", user_name="fixture-user"), error="cannot switch identities")
(root / "terraform.tfstate").unlink()
plan(dict(adopt, principal_type="user"), error="user_name is required")
plan(dict(adopt, principal_type="other"), error="principal_type must be account or user")
plan(dict(adopt, remediation_strategy="delete"), error="Only the disable strategy")
plan(dict(adopt, target_access_key_ids=[]), error="nonempty target set")
plan(dict(adopt, unused_days=0), error="positive integer")
create, _ = plan(adopt)
bad("missing import cannot create", lambda: check(adopt, inv_adopt, create), "Only import")
bad("wrong import map", lambda: prepare(dict(adopt, import_ids={}), inv_adopt), "import_ids")
bad("missing target", lambda: prepare(adopt, dict(inv_adopt, access_keys={})), "Missing key")
bad("missing State", lambda: prepare(current, inv_adopt), "Current State is missing")
bad("ownership conflict", lambda: prepare(adopt, dict(inv_adopt, state_bindings=[
    dict(access_key_id=keys[0], stack_id="fixture-other-stack", address=address(keys[0]))])), "Ownership conflict")
bad("duplicate binding", lambda: prepare(current, dict(inventory,
    state_bindings=inventory["state_bindings"] + inventory["state_bindings"][:1])), "duplicate binding")
bad("wrong identity", lambda: prepare(dict(adopt, account_id="fixture-mismatch"), inv_adopt),
    "does not verify the identity")
bad("unverified authorization", lambda: prepare(adopt, dict(inv_adopt, execution={
    **inv_adopt["execution"], "create_delete_denied": False})), "effective create/delete denial")
bad("target is executor", lambda: prepare(adopt, dict(inv_adopt, execution={
    **inv_adopt["execution"], "access_key_id": keys[0]})), "separate primary-account")
adopt, inv_adopt = (read_json(fixtures[1] / x) for x in ("inputs.user.example.json", "inventory.user.example.json"))
keys = sorted(adopt["target_access_key_ids"])
entries = prepare(adopt, inv_adopt)
assert entries == {address(k): k for k in keys}
imports_file = root / "imports.tf"
imports_file.write_text(render(entries))
terraform(root, "validate", "-no-color")
imports_file.unlink()
create, _ = plan(adopt)
bad("child key absent from State", lambda: check(adopt, inv_adopt, create), "Only import")
inventory = copy.deepcopy(inv_adopt)
inventory["state_bindings"] = [dict(access_key_id=k, stack_id=inventory["stack_id"], address=address(k)) for k in keys]
current = dict(adopt, management_mode="current_state", import_ids={})
bad("wrong child owner", lambda: prepare(adopt, dict(inv_adopt, access_keys={
    **inv_adopt["access_keys"], keys[0]: {**inv_adopt["access_keys"][keys[0]], "user_name": "another-user"}
})), "identity/status mismatch")
make_state("active", 1)
update, _ = plan(current)
check(current, inventory, update)
synthetic_import = copy.deepcopy(update)
for item in synthetic_import["resource_changes"]:
    if item["type"] == TYPE:
        item["change"]["importing"] = {"id": item["change"]["before"]["id"]}
check(adopt, inv_adopt, synthetic_import)
for owner in (None, "another-user"):
    broken = copy.deepcopy(update)
    change = next(rc["change"] for rc in broken["resource_changes"] if rc["type"] == TYPE)
    change["before"]["user_name"] = change["after"]["user_name"] = owner
    bad("wrong or missing planned child owner", lambda: check(current, inventory, broken), "expected user_name")
plan(dict(current, user_name="another-user"), error="cannot switch identities")
make_state("inactive", 2)
for key in keys:
    inventory["access_keys"][key].update(status="inactive", approved_idle_target=False)
no_op, text = plan(current)
check(current, inventory, no_op)
assert "No changes." in text
print("PASS: child-user literal imports, owner checks, status-only update and no-change plan")
print("PASS: synthetic State update/no change; safety, input, identity, State ownership and import gate cases")
print("SKIP: live import/read/apply and cloud destroy; synthetic import JSON checks the gate contract only")
