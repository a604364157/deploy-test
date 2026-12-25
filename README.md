# terraform-volcenginecc-ecs-instance-eip-binding

A Terraform module for adding missing EIPs to an existing ECS instance.

## 1. Overview

Bring an existing ECS instance to at least two EIPs. Supply the ECS ID and verified endpoints with distinct private IPv4 addresses. The module allocates only the missing ordinary EIPs and binds them to those endpoints; the ECS instance and its existing EIPs remain in place.

## 2. Usage

Start with `examples/basic` or `examples/complete`, or call the module by local path from your own root.

```hcl
module "remediation" {
  source = "../terraform-volcenginecc-ecs-instance-eip-binding"

  deployment_phase   = var.deployment_phase
  target_resource_id = var.target_resource_id
  binding_targets    = var.binding_targets
  bandwidth_mbps     = var.bandwidth_mbps
  billing_mode       = var.billing_mode
  project_name       = var.project_name
}
```

In the root, declare `volcengine/volcenginecc` 0.0.84 and configure a persistent backend. Use the ECS region and inject credentials through `VOLCENGINE_ACCESS_KEY` and `VOLCENGINE_SECRET_KEY` or a managed identity.

```hcl
provider "volcenginecc" {
  region = var.region
}
```

Allocate first, then bind in the same State. Check the saved plan at both stages. Follow the [lifecycle instructions](tests/lifecycle/README.md).

## 3. Examples

- basic: add two EIPs to an ECS instance with none.
- complete: add one EIP to an ECS instance with one; includes retry, skip and cleanup.

## 4. Requirements

| Name | Version |
| --- | --- |
| Terraform | `1.5.7` (execution version) |
| volcengine/volcenginecc | `= 0.0.84` |

## 5. Providers

| Name | Source |
| --- | --- |
| volcenginecc | volcengine/volcenginecc |

## 6. Resources

| Mode | Type | Name |
| --- | --- | --- |
| managed | [volcenginecc_vpc_eip](https://registry.terraform.io/providers/volcengine/volcenginecc/0.0.84/docs/resources/vpc_eip) | `this` |

## 7. Inputs

| Name | Type | Default | Required in create mode | Description |
| --- | --- | --- | --- | --- |
| `deployment_phase` | string | — | yes | Start with `allocate`; use `bind` only after all allocation IDs are in the same State. |
| `target_resource_id` | string | — | yes | Existing ECS ID. |
| `binding_targets` | map(object) | — | yes | Frozen endpoint map with `instance_type`, `instance_id` and `private_ip_address`. EcsInstance must match the ECS ID; verify ENI ownership externally. |
| `bandwidth_mbps` | number | — | yes | Integer, 1–500 for bandwidth billing or 1–200 for traffic billing. |
| `billing_mode` | string | — | yes | `pay_by_bandwidth` or `pay_by_traffic`. |
| `project_name` | string | — | yes | Verified EIP project in the deployment account. |
| `remediation_strategy` | string | `create_and_bind` | no | The only allowed strategy. |
| `eip_name` | string | `null` | no | Optional EIP name; omit for the service default. |
| `tags` | map(string) | `{}` | no | Optional labels; reserved prefixes such as `volc:` and `sys:` are rejected. |

## 8. Outputs

| Name | Type | Description |
| --- | --- | --- |
| `target_resource_id` | string | Original ECS ID. |
| `selected_strategy` | string | Always `create_and_bind`. |
| `eip_ids` | map(string) | New allocation IDs by endpoint key. |
| `eip_addresses` | map(string) | New public IPv4 addresses by endpoint key. |
| `binding_results` | map(object) | Provider State reports target type, target ID, private IPv4 and EIP status; fields can be null until binding. Confirm via live read-back. |

## 9. Notes

- Use a verified live count to calculate the initial shortfall: add two for zero, one for one and skip new Deploys at two or more. Keep the endpoint map and State after the first run. Stop and reconcile if State is missing or resources may have been left behind.
- The original owners retain the ECS instance, NICs, VPC, subnets, disks, security groups and existing EIPs. No port rules or imports are needed. Cleanup detaches and releases only this stack's new EIPs.
- Project and ISP are create-only. Change the project, endpoints, target or keys only through a separate process. Compare the saved plan against the frozen inputs; binding must not create, replace or delete anything.
- The service treats `DirectMode` as write-only; omitting it selects ordinary binding. An empty tag map omits the tag field. Verify cloud read-back and a second plan for association fields and tags.
- Only offline checks have been run. See the [validation record](docs/real-cloud-validation.md) for Deploy, live association, cleanup and original ECS relationship collection. ENI relationships alone do not satisfy the rule.
