# COMPLETE ECS EIP Binding Example

## 1. Overview

Exercise optional naming and tags, either pay-as-you-go billing mode, and retry binding with the same EIP.

## 2. Usage

This example pins candidate Registry release `1.0.0`, which must be available before initialization. Copy `terraform.tfvars.example` to `terraform.tfvars`, fill in approved test values, and configure a durable backend. Verify that the ECS is in the same region and has no EIP. Set the shell variable `target_resource_id` to the trusted ECS ID and install `jq`.

```shell
terraform init
check_plan() {
  terraform show -json "$2" | jq -e --arg stage "$1" \
    --arg address module.remediation.volcenginecc_vpc_eip.eip \
    --arg target "$target_resource_id" --arg eip_id "$3" -f plan-contract.jq
}
terraform plan -var='deployment_phase=allocate' -out=allocate.tfplan &&
  check_plan allocate allocate.tfplan "" && terraform apply allocate.tfplan
expected_eip_id=$(terraform output -raw eip_id)
terraform plan -var='deployment_phase=bind' -out=bind.tfplan &&
  check_plan bind bind.tfplan "$expected_eip_id" && terraform apply bind.tfplan
terraform plan -var='deployment_phase=bind'
terraform plan -destroy -var='deployment_phase=bind' -out=cleanup.tfplan &&
  check_plan cleanup cleanup.tfplan "$expected_eip_id" && terraform apply cleanup.tfplan
```
The first plan may create one unbound EIP. The binding plan may only update that recorded EIP in place. Expect no changes on the final normal Plan. The last two commands preview and execute a destroy limited to this EIP. See `../../tests/lifecycle/README.md` for plan checks.

## 3. Requirements

| Name | Version |
| --- | --- |
| Terraform | >= 1.5.7 (run and validate with 1.5.7) |
| volcengine/volcenginecc | = 0.0.83 |

## 4. Providers

| Name | Source |
| --- | --- |
| `volcenginecc` | `volcengine/volcenginecc` |

## 5. Resources

| Name | Description |
| --- | --- |
| `module.remediation` | Calls the local root module to allocate and bind the EIP. |

## 6. Inputs

| Name | Description |
| --- | --- |
| `region` | Region of the existing ECS. |
| `remediation_strategy` | Fixed remediation strategy. |
| `deployment_phase` | Required. Run `allocate`, then set `bind` after State is saved. |
| `target_resource_id` | Required. Existing ECS ID; keep it fixed for the stack. |
| `bandwidth_mbps` | Required. Integer: 1–500 for bandwidth or 1–200 for traffic. |
| `billing_mode` | Required. `pay_by_bandwidth` or `pay_by_traffic`. |
| `project_name` | Required. Verified project name; changes can cause replacement. |
| `eip_name` | Optional. Omit to use the cloud-assigned name. |
| `tags` | Optional. Tag keys cannot use `volc:` or `sys:` prefixes. |

## 7. Outputs

| Name | Description |
| --- | --- |
| `target_resource_id` | Original ECS ID. |
| `selected_strategy` | Fixed remediation strategy. |
| `eip_id` | Allocation ID reported by the provider. |
| `eip_address` | Public IPv4 reported by the provider. |
| `bound_instance_id` | Instance ID when the provider reports `Attached`; otherwise null. |

## 8. Example

Complete exposes name and tags and supports either pay-as-you-go billing mode.

## 9. Notes

Supply credentials via provider environment variables or a profile. Cleanup unbinds and releases only this EIP; the ECS, VPC, subnet, disks and security groups are kept. Cloud validation is pending.On binding failure, keep the original State and verify the allocation ID, cloud status and target. Generate a fresh plan and confirm an update to that EIP only. Stop if the recorded allocation or its status is uncertain.
