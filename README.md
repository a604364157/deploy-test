# terraform-volcenginecc-idle-access-key-cleanup

Disable selected existing credentials through the standalone IAM AccessKey resource.

## 1. Overview

Disable existing keys identified by Config for one primary account or one IAM user. After verifying ownership and State, bind each target to a standalone IAM AccessKey resource and set it inactive. The parent identity and untargeted keys stay with their current owner.

## 2. Usage

Use the Registry address and version below. Pin the Provider version, configure a backend and provide credentials through the execution environment. See the basic example for the full sequence.

InfraManager can use repository root `/` directly. `cloud_control_endpoint` defaults to BOE. Run `scripts/prepare_imports.py` with `--root` for both import preparation and saved-plan verification. This uses addresses without the `module.remediation.` prefix. Supply a verified inventory and apply only the saved plan that passed the check. Keep the original entry point for existing State.

```hcl
module "remediation" {
  region                 = var.region
  cloud_control_endpoint = var.cloud_control_endpoint
  source  = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"
  version = "1.0.0"
  principal_type        = "account"
  account_id            = var.account_id
  target_resource_id    = var.target_resource_id
  target_access_key_ids = var.target_access_key_ids
  unused_days           = var.unused_days
  management_mode       = "adopt"
}
```


## 3. Examples

- basic: Import one verified primary account AK and set it inactive.
- complete: Process a batch for one primary account or one IAM user, reuse State and check ownership conflicts.

## 4. Requirements

| Name | Version |
| --- | --- |
| Terraform | `>= 1.5.7`; this workflow runs on `1.5.7` |
| `volcengine/volcenginecc` | `>= 0.0.83` |

## 5. Providers

| Name | Source |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 6. Resources

| Mode | Type | Name |
| --- | --- | --- |
| Import existing | Resource | [`volcenginecc_iam_accesskey.existing`](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.83/docs/resources/iam_accesskey) |
| Local identity lock | Resource | [`terraform_data.identity`](https://developer.hashicorp.com/terraform/language/resources/terraform-data) |

## 7. Inputs

| Name | Type | Default | Required in create mode | Description |
| --- | --- | --- | --- | --- |
| `cloud_control_endpoint` | `string` | `"cloudcontrol.cn-guilin-boe.volcengineapi-test.com"` | No | Cloud Control endpoint; pass `null` for the Provider default. |
| `region` | `string` | `null` | No | Provider region; if omitted, use the runtime environment. |
| `account_id` | `string` | None | No create mode; required here | Owning account ID; verify it against the execution identity. |
| `target_resource_id` | `string` | None | No create mode; required here | Config audit parent ID, used to lock the stack identity. It is not an AK import ID. |
| `unused_days` | `number` | None | No create mode; required here | Positive threshold from the installed Config rule: `MaxUnusedDays` for accounts or `UnusedDays` for users. |
| `principal_type` | `string` | None | No create mode; required here | Choose `account` or `user` for the lifetime of the stack. |
| `user_name` | `string` | `null` | Required only for child users | Actual IAM UserName for a child user; leave null for a primary account. |
| `target_access_key_ids` | `set(string)` | None | No create mode; required here | Existing keys selected by the original rule and verified for remediation. Keep already bound IDs. |
| `management_mode` | `string` | None | No create mode; required here | `adopt` permits import of unbound targets; `current_state` requires all targets to be bound. |
| `remediation_strategy` | `string` | `"disable"` | No | Only `disable` is allowed; disables existing AKs. |

## 8. Outputs

| Name | Type | Description |
| --- | --- | --- |
| `selected_strategy` | `string` | Always `disable`. |
| `principal_type` | `string` | Requested identity type. |
| `requested_access_key_ids` | `set(string)` | Requested target and retained AK IDs. |
| `managed_access_key_ids` | `set(string)` | AK IDs recorded by the Provider. Values may be unknown until read; this is not a Config compliance result. |

## 9. Notes

- Verify the exact targets and actual threshold using the original rule and complete, current data. Missing valid last-use timestamps also match the primary account rule. Rule out missing data, invalid times and duplicates first. The executor must be a different key on the same primary account.
- The platform must prove create/delete denial and enforce `scripts/prepare_imports.py check-plan`. Stop if either control is unavailable. HCL `prevent_destroy` cannot block creation when an import is omitted.
- Keep one identity per persistent stack. Retain managed keys on repeat events. Leave keys owned by another State with their current owner. Hand off State before ending management; do not run `destroy`.
- Use an execution credential separate from the target keys. For IAM users, verify the actual `UserName` as well as the Config parent ID. After disabling the keys, verify they still exist and rerun the corresponding Config rule.
