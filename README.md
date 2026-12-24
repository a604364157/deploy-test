# terraform-volcenginecc-ecs-instance-eip-binding

Allocate a standard public IP for an existing ECS instance, then bind it to the primary private IPv4 on the primary NIC using the same State.

## 1. Overview

Allocate a standard public IP for an existing ECS instance, then bind it to the primary private IPv4 on the primary NIC using the same State.

## 2. Usage

```hcl
module "remediation" {
  source = "./path-to-module"

  region             = var.region
  deployment_phase   = var.deployment_phase
  target_resource_id = var.target_resource_id
  project_name       = var.project_name
  bandwidth_mbps     = 1
  billing_mode       = "pay_by_traffic"
}
```
The module configures its provider. Use the existing ECS region; when `region` is omitted, the provider uses `VOLCENGINE_REGION`. Direct root deployment defaults to the BOE Cloud Control endpoint. Set `cloud_control_endpoint = null` to use the provider's endpoint selection, or set an explicit endpoint. Configure the durable backend in the deployment root and supply credentials through runtime environment variables or `VOLCENGINE_PROFILE`.

## 3. Examples

- basic: required inputs and the two deployment steps.
- complete: all inputs, failure retry and cleanup.

Both published examples pin the candidate Registry release `1.0.0`. Direct initialization requires that release to be available. Before release, run `bash tests/validate.sh` to validate against a temporary copy of the local source.

## 4. Requirements

| Name | Version |
| --- | --- |
| Terraform | >= 1.5.7 (run and validate with 1.5.7) |
| volcengine/volcenginecc | = 0.0.83 |

## 5. Providers

| Name | Source |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 6. Resources

| Mode | Type | Name |
| --- | --- | --- |
| create_and_bind | resource | [`volcenginecc_vpc_eip.eip`](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.83/docs/resources/vpc_eip) |

## 7. Inputs

| Name | Type | Default | Required in create mode | Description |
| --- | --- | --- | --- | --- |
| `region` | string | `null` | No | Target ECS region; null uses `VOLCENGINE_REGION`. |
| `cloud_control_endpoint` | string | `cloudcontrol.cn-guilin-boe.volcengineapi-test.com` | No | Cloud Control endpoint; null leaves selection to the provider. |
| `remediation_strategy` | string | `create_and_bind` | No | Fixed remediation strategy. |
| `deployment_phase` | string | — | Yes | Required. Run `allocate`, then set `bind` after State is saved. |
| `target_resource_id` | string | — | Yes | Required. Existing ECS ID; keep it fixed for the stack. |
| `bandwidth_mbps` | number | — | Yes | Required. Integer: 1–500 for bandwidth or 1–200 for traffic. |
| `billing_mode` | string | — | Yes | Required. `pay_by_bandwidth` or `pay_by_traffic`. |
| `project_name` | string | — | Yes | Required. Verified project name; changes can cause replacement. |
| `eip_name` | string | `null` | No | Optional. Omit to use the cloud-assigned name. |
| `tags` | map(string) | `{}` | No | Optional. Tag keys cannot use `volc:` or `sys:` prefixes. |

## 8. Outputs

| Name | Type | Description |
| --- | --- | --- |
| `target_resource_id` | string | Original ECS ID. |
| `selected_strategy` | string | Fixed remediation strategy. |
| `eip_id` | string | Allocation ID reported by the provider. |
| `eip_address` | string | Public IPv4 reported by the provider. |
| `bound_instance_id` | string | Instance ID when the provider reports `Attached`; otherwise null. |

## 9. Notes

- Verify account, region, project, target ECS and its primary private IPv4 before creation. If it already has an EIP, refresh Config and audit again. This module manages the new EIP and its binding. No import is needed.
- After `allocate`, record the EIP ID. Then keep `bind` and use the same State. Check the saved plan: binding may only update that EIP in place; cleanup may only delete it. Stop if State is lost, allocation is uncertain, the target changes, or a replacement appears in the plan.
- Keep the stack when the rule becomes compliant or is disabled. Expect a normal second Plan to report no changes. On Config refresh, verify both the EIP type and the new ID on the same relationship.
- `draft`: offline checks only. Single-Apply is `provider-blocked`; the two-stage Config / InfraManager integration is `deployment-pending`. Cloud creation, read-back, retry, idempotence and cleanup are unverified.
