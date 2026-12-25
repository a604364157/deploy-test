output "remediation_strategy" {
  value       = var.remediation_strategy
  description = "Explicitly selected remediation mode."
}

output "target_resource_id" {
  value       = var.target_resource_id
  description = "Original audit identifier."
}

output "target_user_name" {
  value       = var.target_user_name
  description = "Requested IAM UserName."
}

output "selected_policy_name" {
  value       = local.name
  description = "Requested policy name."
}

output "selected_policy_type" {
  value       = local.type
  description = "Requested policy type; new policies are Custom."
}

output "managed_policy_id" {
  value       = one(volcengine_iam_policy.custom[*].id)
  description = "Provider ID of the Custom policy; null when attaching an existing policy."
}

output "attachment_result" {
  value = {
    user_name     = volcengine_iam_user_policy_attachment.target.user_name
    policy_name   = volcengine_iam_user_policy_attachment.target.policy_name
    policy_type   = volcengine_iam_user_policy_attachment.target.policy_type
    attachment_id = volcengine_iam_user_policy_attachment.target.id
  }
  description = "Managed direct IAM attachment. This does not report Config audit status."
}
