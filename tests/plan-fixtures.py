#!/usr/bin/env python3
"""Build isolated fake inputs and State to exercise real Terraform plans."""
import copy
import json
import sys
from pathlib import Path

step, base = sys.argv[1:]
base = Path(base)


def read(name):
    return json.loads((base / name).read_text())


def write(name, contents):
    (base / name).write_text(json.dumps(contents) + "\n")


if step == "prepare":
    values = {
        "region": "cn-beijing",
        "bandwidth_mbps": 1,
        "billing_mode": "pay_by_traffic",
        "project_name": "offline-test",
        "target_resource_id": "i-offline",
        "deployment_phase": "allocate",
        "remediation_strategy": "create_and_bind",
        "eip_name": None,
        "tags": {},
        "binding_targets": {
            "primary": {"instance_type": "EcsInstance", "instance_id": "i-offline", "private_ip_address": "192.0.2.11"},
            "secondary": {"instance_type": "NetworkInterface", "instance_id": "eni-offline", "private_ip_address": "192.0.2.12"},
        },
    }
    write("root.tfvars.json", {k: v for k, v in values.items() if k != "region"})
    for name, count, targets, extra in (
        ("two", 0, values["binding_targets"], {}),
        ("one", 1, {"secondary": values["binding_targets"]["secondary"]},
         {"billing_mode": "pay_by_bandwidth", "bandwidth_mbps": 500, "eip_name": "offline-test", "tags": {"purpose": "test"}}),
        ("already", 2, {}, {}),
    ):
        sample = {**values, "binding_targets": targets, **extra}
        write(f"{name}.tfvars.json", sample)
        phase = sample.pop("deployment_phase")
        write(f"{name}.receipt.json", {
            "state_verified": True, "phase": phase, "state_phase": phase,
            "allow_new_allocations": bool(targets), "initial_distinct_eip_count": count,
            "inputs": sample, "allocation_ids": {},
        })
    for name, key in (("no-bandwidth", "bandwidth_mbps"), ("no-billing", "billing_mode")):
        write(f"{name}.tfvars.json", {k: v for k, v in values.items() if k != key})
    write("shrink.tfvars.json", {**values, "binding_targets": {"primary": values["binding_targets"]["primary"]}})
    for name, ip in (("duplicate", "192.0.2.11"), ("not-ipv4", "2001:db8::1")):
        sample = copy.deepcopy(values)
        sample["binding_targets"]["secondary"]["private_ip_address"] = ip
        write(f"{name}.tfvars.json", sample)
elif step == "seed":
    receipt = read("two.receipt.json")
    targets = receipt["inputs"]["binding_targets"]
    ids = {"primary": "eip-offlineprimary", "secondary": "eip-offlinesecondary"}
    provider = 'provider["registry.terraform.io/volcengine/volcenginecc"]'
    schema = read("schema.json")["provider_schemas"]["registry.terraform.io/volcengine/volcenginecc"]
    eip_schema = schema["resource_schemas"]["volcenginecc_vpc_eip"]
    eip_attributes = eip_schema["block"]["attributes"]
    for name in ("instance_type", "instance_id", "private_ip_address"):
        assert eip_attributes[name]["optional"] and eip_attributes[name]["computed"], name
    attributes_by_key = {
        change["index"]: change["change"]["after"] for change in read("two.plan.json")["resource_changes"]
    }
    for name, is_bound in (("allocated", set()), ("partial", {"primary"}), ("bound", set(targets))):
        instances = []
        for i, (key, target) in enumerate(targets.items()):
            attributes = {**attributes_by_key[key], "id": ids[key], "allocation_id": ids[key],
                          "eip_address": f"198.51.100.{i + 10}", "status": "Attached" if key in is_bound else "Available"}
            if key in is_bound:
                attributes.update(target)
                if target["instance_type"] == "EcsInstance":
                    attributes["release_with_instance"] = False
            instances.append({"index_key": key, "schema_version": eip_schema["version"], "attributes": attributes,
                              "sensitive_attributes": []})
        results = {
            item["index_key"]: {field: item["attributes"].get(field)
                                for field in ("instance_type", "instance_id", "private_ip_address", "status")}
            for item in instances
        }
        string_by_key = ["object", {key: "string" for key in targets}]
        result_type = ["object", {key: ["object", {field: "string" for field in result}]
                                   for key, result in results.items()}]
        outputs = {
            "target_resource_id": ("string", receipt["inputs"]["target_resource_id"]),
            "selected_strategy": ("string", "create_and_bind"),
            "eip_ids": (string_by_key, ids),
            "eip_addresses": (string_by_key, {item["index_key"]: item["attributes"]["eip_address"] for item in instances}),
            "binding_results": (result_type, results),
        }
        write(f"{name}.tfstate", {
            "version": 4, "terraform_version": "1.5.7", "serial": 1, "lineage": "synthetic-offline-fixture",
            "outputs": {key: {"type": item[0], "value": item[1]} for key, item in outputs.items()},
            "resources": [{
                "module": "module.remediation", "mode": "managed", "type": "volcenginecc_vpc_eip",
                "name": "this", "provider": provider, "instances": instances,
            }],
        })
    receipt.update(phase="bind", allocation_ids=ids, allow_new_allocations=False)
    write("bind.receipt.json", receipt)
    receipt.update(phase="cleanup", state_phase="bind")
    write("cleanup.receipt.json", receipt)
elif step == "assert":
    expected = {
        "two": {"primary": ["create"], "secondary": ["create"]},
        "one": {"secondary": ["create"]}, "already": {},
        "bind": {"primary": ["update"], "secondary": ["update"]},
        "retry": {"primary": ["no-op"], "secondary": ["update"]},
        "repeat": {"primary": ["no-op"], "secondary": ["no-op"]},
        "cleanup": {"primary": ["delete"], "secondary": ["delete"]},
    }
    for name, actions in expected.items():
        observed = {item["index"]: item["change"]["actions"]
                    for item in read(f"{name}.plan.json").get("resource_changes", [])}
        assert observed == actions, (name, observed, actions)
        print(f"Checked plan actions: {name}")
    assert all(change["actions"] == ["no-op"] for change in read("repeat.plan.json")["output_changes"].values())
else:
    raise SystemExit("Unknown fixture stage")
