locals {
  bind = var.deployment_phase == "bind"
  endpoints_match_target = alltrue([
    for endpoint in var.binding_targets :
    endpoint.instance_type != "EcsInstance" || endpoint.instance_id == var.target_resource_id
    if endpoint != null
  ])
  bandwidth_matches_billing = var.billing_mode != "pay_by_traffic" || var.bandwidth_mbps <= 200
}

# Both stages use the same addresses. Update the existing allocation to
# bind it only after the allocate stage is recorded in persistent State.
resource "volcenginecc_vpc_eip" "this" {
  for_each = var.binding_targets

  billing_type = var.billing_mode == "pay_by_bandwidth" ? 2 : 3
  bandwidth    = var.bandwidth_mbps
  isp          = "BGP"
  project_name = var.project_name
  name         = var.eip_name
  tags         = length(var.tags) == 0 ? null : [for key, value in var.tags : { key = key, value = value }]

  instance_type         = local.bind ? each.value.instance_type : null
  instance_id           = local.bind ? each.value.instance_id : null
  private_ip_address    = local.bind ? each.value.private_ip_address : null
  release_with_instance = local.bind && each.value.instance_type == "EcsInstance" ? false : null
  # Omit DirectMode to use the service default (ordinary binding).

  lifecycle {
    precondition {
      condition     = local.endpoints_match_target
      error_message = "Every EcsInstance endpoint must reference target_resource_id."
    }
    precondition {
      condition     = local.bandwidth_matches_billing
      error_message = "pay_by_traffic supports bandwidth_mbps of at most 200."
    }
  }
}
