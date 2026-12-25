# COMPLETE ECS Instance EIP Binding Example

## 1. Overview

Add one EIP to an ECS instance that already has one and keep its original binding. This example covers names and tags, retries in the same State, skipping new allocation when already compliant, and cleanup.

## 2. Usage

In this directory, copy `terraform.tfvars.example` to `terraform.tfvars` and supply the runtime values. Configure a private persistent backend and a fixed execution identity, account and region in the root. Follow the [lifecycle instructions](../../tests/lifecycle/README.md) and check every saved plan against the frozen inputs before applying. These commands are for authorized tests only. Cleanup applies a reviewed destroy plan.

```bash
terraform init
terraform plan -out=allocate.tfplan
terraform apply allocate.tfplan
terraform plan -var=deployment_phase=bind -out=bind.tfplan
terraform apply bind.tfplan
terraform plan -var=deployment_phase=bind -detailed-exitcode
terraform plan -destroy -var=deployment_phase=bind -out=cleanup.tfplan
terraform apply cleanup.tfplan
```

Record every allocation ID after the first apply, then run bind. Keep the configuration at `bind` after success. A normal second plan must report no changes (exit code 0). Cleanup only deletes the reviewed EIPs in this stack.

## 3. Requirements

| Name | Version |
| --- | --- |
| Terraform | `1.5.7` (execution version) |
| volcengine/volcenginecc | `= 0.0.84` |

## 4. Providers

| Name | Source |
| --- | --- |
| volcenginecc | volcengine/volcenginecc |

## 5. Resources

| Name | Description |
| --- | --- |
| `module.remediation` | Allocates EIPs and then binds them to the verified endpoints. |

## 6. Inputs

| Name | Description |
| --- | --- |
| `region` | Provider region; match the existing ECS. |
| `deployment_phase` | Start with `allocate`; use `bind` only after all allocation IDs are in the same State. |
| `target_resource_id` | Existing ECS ID. |
| `binding_targets` | Frozen endpoint map with `instance_type`, `instance_id` and `private_ip_address`. EcsInstance must match the ECS ID; verify ENI ownership externally. |
| `bandwidth_mbps` | Integer, 1–500 for bandwidth billing or 1–200 for traffic billing. |
| `billing_mode` | `pay_by_bandwidth` or `pay_by_traffic`. |
| `project_name` | Verified EIP project in the deployment account. |
| `remediation_strategy` | The only allowed strategy. |
| `eip_name` | Optional EIP name; omit for the service default. |
| `tags` | Optional labels; reserved prefixes such as `volc:` and `sys:` are rejected. |

## 7. Outputs

| Name | Description |
| --- | --- |
| `target_resource_id` | Original ECS ID. |
| `selected_strategy` | Always `create_and_bind`. |
| `eip_ids` | New allocation IDs by endpoint key. |
| `eip_addresses` | New public IPv4 addresses by endpoint key. |
| `binding_results` | Provider State reports target type, target ID, private IPv4 and EIP status; fields can be null until binding. Confirm via live read-back. |

## 8. Example

Deduplicate relationship IDs and provide one free endpoint for a verified count of one. Skip a new Deploy at two or more; test an empty map only in a fresh test stack. After a binding failure, continue at `bind` with the same State and map; do not allocate again.

## 9. Notes

Use a managed identity or inject credentials through the provider's environment variables. Retain the original endpoints and State; repeatability requires a no-change second plan. Cleanup detaches and releases only this stack's EIPs and preserves the original ECS, EIPs and network.
