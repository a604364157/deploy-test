# COMPLETE IAM User Policy Binding Example

## 1. Overview

This example uses one module to select an existing policy or request creation and attachment of a custom policy. It also covers conditional ownership and safe exit.

## 2. Usage

In this directory, set the verified audit ID and username, Provider region and inputs for the selected mode. Configure runtime credentials and persistent State in the calling root. Stop at Plan; the expected result is `provider-blocked`.

For existing policies, verify ownership before reusing an address, previewing import or rejecting a conflict. For new policies, set `custom_policy_name` and the full `custom_policy_document`. See [ownership and exit](../../docs/ownership.md).

Only after the blockers are resolved and the run is authorized, use the full sequence below. The normal Plan after Apply must show no changes. Transfer any original user out of remediation ownership before considering Destroy.

```shell
terraform init
terraform plan
terraform apply
terraform plan
terraform destroy
```

## 3. Requirements

| Name | Version |
|---|---|
| Terraform | `>= 1.5.7` (verified with 1.5.7) |
| volcengine/volcenginecc | `= 0.0.84` |

## 4. Providers

| Name | Source |
|---|---|
| volcenginecc | `volcengine/volcenginecc` |

## 5. Resources

| Name | Description |
|---|---|
| `module.remediation` | Both selectable modes |

## 6. Inputs

| Name | Description |
|---|---|
| `region` | Provider region configured by the caller. |
| `remediation_strategy` | Explicitly select one of the two modes. |
| `target_resource_id` | Original Config audit identifier. |
| `target_user_name` | Verified IAM UserName in the target account. |
| `existing_policy_name` | Name of the existing policy. |
| `existing_policy_type` | `System` or `Custom`. |
| `custom_policy_name` | Fixed name of the new policy. |
| `custom_policy_document` | Full IAM policy JSON, up to 6,144 characters; sensitive. |
| `custom_policy_description` | Optional description of up to 128 characters. |

## 7. Outputs

| Name | Description |
|---|---|
| `remediation_strategy` | Selected mode; both modes are blocked. |

## 8. Example

This example covers both modes and conditional ownership preview.

## 9. Notes

Use credentials from the runtime environment. Reuse the original State and retain the configuration and attachment on deactivation. Protect the original user, external policies and unrelated bindings.

Delete a new policy only after verifying ownership, detaching the managed binding and ruling out external use.
