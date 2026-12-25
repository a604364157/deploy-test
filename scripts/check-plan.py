#!/usr/bin/env python3
"""Inspect a saved Terraform plan. Runs no Terraform or cloud commands."""
import json
import sys
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check(mode, plan, receipt):
    require(plan["terraform_version"] == "1.5.7", "expected Terraform 1.5.7")
    require(plan["format_version"].split(".")[0] == "1", "unsupported plan JSON format")
    require(not plan.get("errored"), "plan has errors")

    # Receipt comes from the deployment controller after live preflight and
    # state lookup. It is not an input the Config event can authorize itself.
    require(receipt["state_verified"] is True, "State route unavailable or unverified")
    require(receipt["phase"] == mode, "operation does not match the approved phase")
    require(receipt["state_phase"] in ("allocate", "bind"), "invalid recorded phase")
    initial_count = receipt["initial_distinct_eip_count"]
    require(type(initial_count) is int and initial_count >= 0, "invalid initial EIP count")
    intent = receipt["inputs"]
    require(set(intent) == {
        "region", "target_resource_id", "binding_targets", "remediation_strategy",
        "bandwidth_mbps", "billing_mode", "project_name", "eip_name", "tags",
    }, "receipt must freeze all deployment inputs")
    targets = intent["binding_targets"]
    require(len(targets) == max(0, 2 - initial_count), "endpoint count does not match initial shortfall")
    require(intent["remediation_strategy"] == "create_and_bind", "wrong strategy")
    variables = {name: item["value"] for name, item in plan["variables"].items()}
    for name, value in intent.items():
        # Terraform omits an unset null input in some saved plan JSON.
        require(variables.get(name) == value and (name in variables or value is None),
                f"input differs from frozen intent: {name}")
    require(variables["deployment_phase"] == (receipt["state_phase"] if mode == "cleanup" else mode),
            "unexpected deployment phase in plan")

    known = receipt["allocation_ids"]
    require(set(known) <= set(targets) and all(isinstance(i, str) and i for i in known.values())
            and len(set(known.values())) == len(known), "invalid recorded allocation IDs")
    require(mode != "allocate" or receipt["state_phase"] == "allocate",
            "cannot return to allocate after starting binding")
    require(mode != "bind" or set(known) == set(targets), "bind requires all allocations in State")
    require(mode != "allocate" or set(known) == set(targets) or receipt["allow_new_allocations"] is True,
            "new allocations require verified absence of orphan allocations")

    expected = {f'module.remediation.volcenginecc_vpc_eip.this[{json.dumps(key)}]': key for key in targets}
    seen = set()
    endpoints = ("instance_type", "instance_id", "private_ip_address")
    for resource in plan.get("resource_changes", []):
        require(resource["mode"] == "managed" and resource["type"] == "volcenginecc_vpc_eip"
                and resource["provider_name"] == "registry.terraform.io/volcengine/volcenginecc"
                and resource["address"] in expected and not resource.get("previous_address")
                and not resource.get("deposed"), "plan contains an unmanaged, moved or deposed object")
        key = expected[resource["address"]]
        require(key not in seen, "plan contains duplicate EIP addresses")
        seen.add(key)
        change = resource["change"]
        require(not change.get("importing"), "plan attempts import")
        actions = change["actions"]
        before, after = change["before"], change["after"]
        if key in known:
            require(before is not None and before.get("id") == known[key], "allocation differs from recorded State")
            if before.get("instance_id"):
                require(mode != "allocate" and all(before.get(f) == targets[key][f] for f in endpoints),
                        "existing binding differs from frozen endpoint")
        else:
            require(mode == "allocate" and before is None, "plan uses an unrecorded allocation")

        if mode == "cleanup":
            require(actions == ["delete"] and after is None, "cleanup must only delete recorded EIPs")
            continue
        require(after is not None, "plan deletes an EIP")
        if mode == "allocate":
            require(actions == (["no-op"] if key in known else ["create"])
                    and not any(after.get(f) for f in endpoints), "allocate must only create unbound EIPs")
        else:
            require(actions in (["update"], ["no-op"])
                    and all(after.get(f) == targets[key][f] for f in endpoints), "bind must update the recorded endpoint in place")
            require(after.get("id") in (None, known[key]), "bind changes the recorded allocation ID")
    require(seen == (set(known) if mode == "cleanup" else set(targets)), "plan omits expected EIP addresses")


if __name__ == "__main__":
    try:
        require(len(sys.argv) == 4 and sys.argv[1] in ("allocate", "bind", "cleanup"),
                "usage: check-plan.py allocate|bind|cleanup PLAN.json RECEIPT.json")
        check(sys.argv[1], json.loads(Path(sys.argv[2]).read_text()), json.loads(Path(sys.argv[3]).read_text()))
    except (ValueError, KeyError, TypeError, OSError) as exc:
        sys.exit(f"Plan refused: {exc}")
    print("Plan matches approved operation and recorded allocations.")
