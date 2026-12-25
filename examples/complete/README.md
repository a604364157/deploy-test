# COMPLETE IAM User Policy Binding Example

## 1. Overview

This standalone template attaches an existing policy or creates and attaches a custom policy. Both modes attach to the existing user without taking ownership of it.

## 2. Usage

In this directory, set the verified audit ID and username, Provider region and inputs for the selected mode. Configure runtime credentials and persistent State in the calling root. Before applying, review that the plan only adds the attachment and, when requested, the new policy.

Copy this directory by itself. Initialization only needs the pinned provider; no child modules are used. For an existing stack, keep the same state and inputs. The upgrade plan should move addresses without recreating the policy or attachment.

Copy either `.tfvars.example` to `terraform.tfvars` and fill in the values. Creation requires a full `custom_policy_document`. See [State and cleanup](../../docs/ownership.md).

Use an authorized environment. The normal Plan after Apply should show no changes. Run Destroy only when you intend to clean up the resources managed by this stack.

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
| volcengine/volcengine | `= 0.0.196` |

## 4. Providers

| Name | Source |
|---|---|
| volcengine | `volcengine/volcengine` |

## 5. Resources

| Name | Description |
|---|---|
| `volcengine_iam_user_policy_attachment.target` | Direct user binding in either mode |
| `volcengine_iam_policy.custom[0]` | New policy in `create_and_attach` only |

## 6. Inputs

| Name | Description |
|---|---|
| `region` | Provider region; defaults to `cn-guilin-boe`. |
| `iam_endpoint` | IAM service hostname without `https://`. Defaults to `volcengineapi-boe-stable.byted.org` in `cn-guilin-boe`; elsewhere the provider selects the endpoint unless overridden. Both BOE test rules explicitly pass the BOE host. |
| `cloud_control_endpoint` | InfraManager input; defaults to `cloudcontrol.cn-guilin-boe.volcengineapi-test.com`. The legacy IAM Provider does not use it for IAM calls. |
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
| `remediation_strategy` | Selected remediation mode. |
| `attachment_result` | Direct attachment identity and Provider ID. |

## 8. Example

This example covers both modes and their respective inputs.

## 9. Notes

Use credentials from the runtime environment. Reuse the original State and retain the configuration and attachment on deactivation. Protect the original user, external policies and unrelated bindings.

Delete a new policy only after verifying ownership, detaching the managed binding and ruling out external use.
