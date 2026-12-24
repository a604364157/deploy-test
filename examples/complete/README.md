# COMPLETE Idle Access Key Cleanup Example



## 1. Overview

Batch-disable existing keys for one primary account or one IAM user. Reuse the same State for repeat events and generate literal imports for unbound targets.

## 2. Usage

Run from this example directory. Terraform downloads `terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc` version `1.0.0` from the Registry. The `scripts/` directory contains the tools that check the saved plan.

Use `inputs.example.json` and `inventory.example.json` for the primary account, or `inputs.user.example.json` and `inventory.user.example.json` for an IAM user. Prepare `terraform.tfvars.json` with the actual rule inputs and build `inventory.local.json` from trusted sources. For an IAM user, `user_name` must match the inventory identity and every target's verified owner; use the IAM user name rather than the user ID. Use a backend with locking, keep the same stack lock across rendering, plan review and execution, and use a separate execution credential from the same account.

```shell
(
  set -e
  umask 077
  terraform init
  python3 ./scripts/prepare_imports.py render terraform.tfvars.json inventory.local.json --out imports.tf
  terraform plan -var-file=terraform.tfvars.json -out=approved.tfplan
  terraform show -json approved.tfplan > approved.plan.json
  python3 ./scripts/prepare_imports.py check-plan terraform.tfvars.json inventory.local.json --plan-json approved.plan.json && terraform apply approved.tfplan || exit $?
  terraform plan -var-file=terraform.tfvars.json
)
# terraform destroy — prohibited for this example
```

After the first run, confirm the bindings in the same State, clear the import map and regenerate the import file. Do not overwrite or reuse an old import file. Apply only the exact plan that passed the gate. The final Plan must show no changes.

## 3. Requirements

| Name | Version |
| --- | --- |
| Terraform | `>= 1.5.7`; this workflow runs on `1.5.7` |
| `volcengine/volcenginecc` | `= 0.0.83` |

## 4. Providers

| Name | Source |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 5. Resources

| Name | Description |
| --- | --- |
| `module.remediation` | Calls the module with `source = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"` and `version = "1.0.0"`; this root declares no cloud resources directly. |

## 6. Inputs

| Name | Description |
| --- | --- |
| `region` | Region for the caller's execution environment. |
| `import_ids` | Map each unbound target AK ID to itself; leave empty if no new imports are needed. |
| `account_id` | Owning account ID; verify it against the execution identity. |
| `target_resource_id` | Config audit parent ID, used to lock the stack identity. It is not an AK import ID. |
| `unused_days` | Positive threshold from the installed Config rule: `MaxUnusedDays` for accounts or `UnusedDays` for users. |
| `principal_type` | Choose `account` or `user` for the lifetime of the stack. |
| `user_name` | Actual IAM UserName for a child user; leave null for a primary account. |
| `target_access_key_ids` | Existing keys selected by the original rule and verified for remediation. Keep already bound IDs. |
| `management_mode` | `adopt` permits import of unbound targets; `current_state` requires all targets to be bound. |
| `remediation_strategy` | Only `disable` is allowed; disables existing AKs. |

## 7. Outputs

| Name | Description |
| --- | --- |
| `selected_strategy` | Always `disable`. |
| `principal_type` | Requested identity type. |
| `requested_access_key_ids` | Requested target and retained AK IDs. |
| `managed_access_key_ids` | AK IDs recorded by the Provider. Values may be unknown until read; this is not a Config compliance result. |

## 8. Example

This is the complete example. Add targets for the same identity: keep existing IDs, and in `adopt` mode populate `import_ids` only for newly unbound targets. Use `current_state` with an empty map for repeat events. Keep separate State for the primary account and each IAM user.

## 9. Notes

- After apply, run `terraform plan` again and confirm that it reports no changes.
- Pass credentials through the runtime environment and restrict access to inputs, plans and State.
- The plan may only import target AKs or update their status. Reject AK creation, replacement and deletion. If a bound key is missing, refresh the audit data and return it to its current owner.
- Hand off State to stop managing a key. Do not run `terraform destroy` or delete the parent or target AKs.
- This example has been checked offline. Platform and Config reassessment remain pending.
