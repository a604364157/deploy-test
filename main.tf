locals {
  binding = var.deployment_phase == "bind"
}

# Both phases use this one address. The caller must check the saved plan
# against the same persistent State before applying either phase.
resource "volcenginecc_vpc_eip" "eip" {
  billing_type          = var.billing_mode == "pay_by_bandwidth" ? 2 : 3
  bandwidth             = var.bandwidth_mbps
  isp                   = "BGP"
  project_name          = var.project_name
  name                  = var.eip_name
  tags                  = length(var.tags) == 0 ? null : [for key, value in var.tags : { key = key, value = value }]
  release_with_instance = false

  instance_type = local.binding ? "EcsInstance" : null
  instance_id   = local.binding ? var.target_resource_id : null
  # Omitting private_ip_address and direct_mode selects the primary private
  # IPv4 on the primary NIC and the service's ordinary binding mode.

  lifecycle {
    precondition {
      condition     = var.billing_mode != "pay_by_traffic" || var.bandwidth_mbps <= 200
      error_message = "pay_by_traffic requires bandwidth_mbps in the range 1–200."
    }
  }
}
