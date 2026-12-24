output "target_resource_id" {
  description = "Original ECS instance ID from the caller."
  value       = var.target_resource_id
}

output "selected_strategy" {
  description = "Fixed remediation strategy."
  value       = var.remediation_strategy
}

output "eip_id" {
  description = "Provider-reported public IP allocation ID."
  value       = volcenginecc_vpc_eip.eip.allocation_id
}

output "eip_address" {
  description = "Provider-reported public IPv4 address."
  value       = volcenginecc_vpc_eip.eip.eip_address
}

output "bound_instance_id" {
  description = "Provider-reported instance ID when EIP status is Attached; null otherwise. Verify the real binding and primary IPv4 separately."
  value       = volcenginecc_vpc_eip.eip.status == "Attached" ? volcenginecc_vpc_eip.eip.instance_id : null
}
