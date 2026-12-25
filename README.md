# terraform-volcenginecc-iam-user-policy-binding

S01 IAM user policy binding · Direct IAM policy attachment.

## 1. Overview

This module defines two ways to grant a policy directly to an existing IAM user: attach an existing policy, or create a custom policy and attach it. The module manages the direct attachment and, when requested, the new policy. The original user remains under its existing ownership.

## 2. Usage

This is the input shape for attaching an existing policy. Configure the region, runtime credentials and persistent State in the calling root. Use credentials for the verified account and review the plan.

```hcl
module "remediation" {
  source               = "../.."
  remediation_strategy = "attach_existing"
  target_resource_id   = var.target_resource_id
  target_user_name     = var.target_user_name
  existing_policy_name = var.existing_policy_name
  existing_policy_type = var.existing_policy_type
}
```

```hcl
provider "volcengine" {
  region = var.region
}
```

## 3. Examples

- basic: Existing policy mode.
- complete: Both modes and their respective inputs.

Use `/examples/complete` for the InfraManager `config_file_path`. Both examples are standalone templates. Initialization requires the pinned provider but no child module download. Reuse the same state for existing stacks; `moved` blocks map the old module addresses to the new root addresses.

## 4. Requirements

| Name | Version |
|---|---|
| Terraform | `>= 1.5.7` (verified with 1.5.7) |
| volcengine/volcengine | `= 0.0.196` |

## 5. Providers

| Name | Source |
|---|---|
| volcengine | `volcengine/volcengine` |

## 6. Resources

| Mode | Type | Name |
|---|---|---|
| attach_existing / create_and_attach | Resource | [volcengine_iam_user_policy_attachment.target](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_user_policy_attachment) |
| create_and_attach | Resource | [volcengine_iam_policy.custom[0]](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_policy) |

## 7. Inputs

| Name | Type | Default | Required in create mode | Description |
|---|---|---|---|---|
| `remediation_strategy` | string | — | Yes | Explicitly select one of the two modes. |
| `target_resource_id` | string | — | Yes | Original Config audit identifier. |
| `target_user_name` | string | — | Yes | Verified IAM UserName in the target account. |
| `existing_policy_name` | string | `null` | No | Name of the existing policy. |
| `existing_policy_type` | string | `null` | No | `System` or `Custom`. |
| `custom_policy_name` | string | `null` | Yes | Fixed name of the new policy. |
| `custom_policy_document` | string (sensitive) | `null` | Yes | Full IAM policy JSON, up to 6,144 characters; sensitive. |
| `custom_policy_description` | string | `null` | No | Optional description of up to 128 characters. |

## 8. Outputs

| Name | Type | Description |
|---|---|---|
| `target_resource_id` | string | Original audit identifier. |
| `target_user_name` | string | Requested IAM username. |
| `selected_policy_name` | string | Selected policy name. |
| `selected_policy_type` | string | Selected type; always Custom for new policies. |
| `remediation_strategy` | string | Selected remediation mode. |
| `managed_policy_id` | string / null | ID of the new policy; null when attaching an existing policy. |
| `attachment_result` | object / null | Direct attachment username, policy name, type and Provider ID. |

## 9. Notes

- The integration must verify the account, Config identifier, IAM UserName, customer approval and State routing. The numeric UserId cannot stand in for UserName or the import ID.
- Reuse the same stack and preserve the original mode, target and policy identity. Retain the configuration once compliant and on deactivation. Changing identities requires a separate migration. Cloud operation has not been verified.
- Inputs for the unselected mode may stay unset and never trigger a lookup or write. No permissions are supplied by default, and policy JSON is never returned.
- Always retain the original user and external policies. See the [Provider evidence](docs/provider-evidence.md) and [lifecycle verification record](docs/real-cloud-validation.md) for the current verification status.

- This Provider is no longer maintained. The module pins version `0.0.196`; verify it in a test account first. Creation requires caller-supplied policy JSON.
