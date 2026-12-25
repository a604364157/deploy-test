output "remediation_strategy" {
  value       = var.remediation_strategy
  description = "Explicitly selected remediation mode."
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
