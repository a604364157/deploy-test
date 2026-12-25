"""Create a synthetic pre-upgrade State for an offline, refresh-disabled Plan."""
import json
import sys
from pathlib import Path

plan_path, state_path = map(Path, sys.argv[1:])
resources = []
for change in json.loads(plan_path.read_text())["resource_changes"]:
    assert change["mode"] == "managed" and not change.get("module_address")
    attrs = dict(change["change"]["after"])
    if change["type"] == "volcengine_iam_policy":
        attrs.update(id=attrs["policy_name"], policy_type="Custom")
    else:
        assert change["type"] == "volcengine_iam_user_policy_attachment"
        attrs["id"] = ":".join(attrs[key] for key in ("user_name", "policy_name", "policy_type"))
    instance = {"schema_version": 0, "attributes": attrs}
    if change["type"] == "volcengine_iam_policy":
        # The previous module also took the policy JSON from a sensitive variable.
        instance["sensitive_attributes"] = [[{"type": "get_attr", "value": "policy_document"}]]
    if "index" in change:
        instance["index_key"] = change["index"]
    resources.append({
        "module": "module.remediation", "mode": "managed", "type": change["type"],
        "name": change["name"], "provider": 'provider["registry.terraform.io/volcengine/volcengine"]',
        "instances": [instance],
    })
state_path.write_text(json.dumps({
    "version": 4, "terraform_version": "1.5.7", "serial": 1,
    "lineage": "4586c20c-02bb-441d-a516-5cbb3f410a21", "outputs": {}, "resources": resources,
}))
