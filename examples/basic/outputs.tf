output "target_resource_id" {
  description = "Original ECS ID."
  value       = module.remediation.target_resource_id
}

output "selected_strategy" {
  description = "Always `create_and_bind`."
  value       = module.remediation.selected_strategy
}

output "eip_ids" {
  description = "New allocation IDs by endpoint key."
  value       = module.remediation.eip_ids
}

output "eip_addresses" {
  description = "New public IPv4 addresses by endpoint key."
  value       = module.remediation.eip_addresses
}

output "binding_results" {
  description = "Provider State reports target type, target ID, private IPv4 and EIP status; fields can be null until binding. Confirm via live read-back."
  value       = module.remediation.binding_results
}
