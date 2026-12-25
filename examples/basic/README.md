# BASIC IAM User Policy Binding Example

## 1. Overview

This example selects the existing policy mode and requires a verified IAM user and existing System or Custom policy. It covers only the existing policy entry point.

## 2. Usage

In this directory, set the verified audit ID and username, Provider region and inputs for the selected mode. Configure runtime credentials and persistent State in the calling root. Stop at Plan; the expected result is `provider-blocked`.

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
| `module.remediation` | Existing policy mode |

## 6. Inputs

| Name | Description |
|---|---|
| `region` | Provider region configured by the caller. |
| `target_resource_id` | Original Config audit identifier. |
| `target_user_name` | Verified IAM UserName in the target account. |
| `existing_policy_name` | Name of the existing policy. |
| `existing_policy_type` | `System` or `Custom`. |

## 7. Outputs

| Name | Description |
|---|---|
| `remediation_strategy` | Selected mode; both modes are blocked. |

## 8. Example

This is the minimal existing policy entry point.

## 9. Notes

Use credentials from the runtime environment. Reuse the original State and retain the configuration and attachment on deactivation. Protect the original user, external policies and unrelated bindings.
