output "remediation_strategy" {
  description = "Selected remediation strategy."
  value       = module.remediation.remediation_strategy
}

output "attachment_result" {
  description = "Managed attachment identity returned by the Provider."
  value       = module.remediation.attachment_result
}
