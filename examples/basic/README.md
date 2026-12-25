# BASIC IAM User Policy Binding Example

## 1. Overview

This example selects the existing policy mode and requires a verified IAM user and existing System or Custom policy. It covers only the existing policy entry point.

## 2. Usage

Copy this directory by itself; initialization only needs the pinned provider. For an existing stack, keep the same state and inputs. The upgrade plan should move the attachment address without recreating it.

In this directory, set the verified audit ID and username, Provider region, and existing policy name and type. Configure runtime credentials and persistent State in the calling root. Before applying, review that the plan adds only the attachment.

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
| `volcengine_iam_user_policy_attachment.target` | Direct attachment of an existing policy |

## 6. Inputs

| Name | Description |
|---|---|
| `region` | Provider region; defaults to `cn-guilin-boe`. |
| `iam_endpoint` | IAM service hostname without `https://`. Defaults to `volcengineapi-boe-stable.byted.org` in `cn-guilin-boe`; elsewhere the provider selects the endpoint unless overridden. |
| `target_resource_id` | Original Config audit identifier. |
| `target_user_name` | Verified IAM UserName in the target account. |
| `existing_policy_name` | Name of the existing policy. |
| `existing_policy_type` | `System` or `Custom`. |

## 7. Outputs

| Name | Description |
|---|---|
| `remediation_strategy` | Selected remediation mode. |
| `attachment_result` | Direct attachment identity and Provider ID. |

## 8. Example

This is the minimal existing policy entry point.

## 9. Notes

Use credentials from the runtime environment. Reuse the original State and retain the configuration and attachment on deactivation. Protect the original user, external policies and unrelated bindings.
