import json
from pathlib import Path
import sys

plan_file, mode, policy_type = sys.argv[1:]
plan = json.loads(Path(plan_file).read_text())
changes = {r["type"]: r for r in plan["resource_changes"]}
expected = {"volcengine_iam_user_policy_attachment"}
create = mode == "-var=remediation_strategy=create_and_attach"
if create:
    expected.add("volcengine_iam_policy")
assert set(changes) == expected and len(plan["resource_changes"]) == len(expected), changes.keys()
assert all(r["change"]["actions"] == ["create"] for r in changes.values())
attachment = changes["volcengine_iam_user_policy_attachment"]
assert attachment["address"].endswith("volcengine_iam_user_policy_attachment.target")
assert attachment["change"]["after"]["user_name"] == "offline-user"
assert attachment["change"]["after"]["policy_type"] == policy_type
assert attachment["change"]["after"]["policy_name"] == ("offline-new" if create else "offline-existing")
if create:
    assert changes["volcengine_iam_policy"]["address"].endswith("volcengine_iam_policy.custom[0]")
    config = plan["configuration"]["root_module"]
    config = config.get("module_calls", {}).get("remediation", {}).get("module", config)
    expression = next(r for r in config["resources"] if r["type"] == attachment["type"])["expressions"]["policy_name"]
    assert "local.name" in expression["references"]
