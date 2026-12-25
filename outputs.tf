output "target_resource_id" {
  description = "Original ECS instance ID supplied by the caller."
  value       = var.target_resource_id

  precondition {
    condition     = local.bandwidth_matches_billing
    error_message = "pay_by_traffic supports bandwidth_mbps of at most 200."
  }
}

output "selected_strategy" {
  description = "Fixed remediation strategy."
  value       = var.remediation_strategy
}

output "eip_ids" {
  description = "New EIP allocation IDs by frozen endpoint key."
  value       = { for key, eip in volcenginecc_vpc_eip.this : key => eip.id }
}

output "eip_addresses" {
  description = "New public IPv4 addresses by frozen endpoint key."
  value       = { for key, eip in volcenginecc_vpc_eip.this : key => eip.eip_address }
}

output "binding_results" {
  description = "Provider State fields for each EIP; verify live binding and perform Config reassessment separately."
  value = {
    for key, eip in volcenginecc_vpc_eip.this : key => {
      instance_type      = eip.instance_type
      instance_id        = eip.instance_id
      private_ip_address = eip.private_ip_address
      status             = eip.status
    }
  }
}
