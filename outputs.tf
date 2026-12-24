output "selected_strategy" {
  description = "Selected fixed strategy; not a Config compliance result."
  value       = var.remediation_strategy
}

output "principal_type" {
  description = "Requested identity type."
  value       = var.principal_type
}

output "requested_access_key_ids" {
  description = "Approved target and retained AK IDs supplied by the caller."
  value       = var.target_access_key_ids
}

output "managed_access_key_ids" {
  description = "AK IDs recorded by the Provider, unknown until imported and read."
  value       = toset([for key in values(volcenginecc_iam_accesskey.existing) : key.access_key_id])
}
