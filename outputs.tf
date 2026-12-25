output "remediation_strategy" {
  value       = var.remediation_strategy
  description = "Selected mode. Both modes currently fail closed."

  precondition {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", local.name))
    error_message = "The selected policy name is required and must contain 1 to 64 valid IAM policy name characters."
  }
  precondition {
    condition     = try(contains(["System", "Custom"], local.type), false)
    error_message = "attach_existing requires existing_policy_type = System or Custom."
  }
  precondition {
    condition = local.existing ? true : try(
      length(var.custom_policy_document) <= 6144 &&
      startswith(jsonencode(local.document.Statement), "[") &&
      length(local.document.Statement) > 0,
      false
    )
    error_message = "create_and_attach requires IAM policy JSON up to 6144 characters with a nonempty Statement array. IAM service validation is still required."
  }
  precondition {
    condition     = local.existing || try(length(var.custom_policy_description) <= 128, var.custom_policy_description == null)
    error_message = "custom_policy_description must not exceed 128 characters in create_and_attach."
  }
  precondition {
    condition     = local.blocker == null
    error_message = "provider-blocked (${var.remediation_strategy}): ${coalesce(local.blocker, "unsupported strategy")} See docs/provider-evidence.md."
  }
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
  value       = tostring(null)
  description = "No policy ID is available in this blocked build."
}

output "attachment_result" {
  value       = null
  description = "No binding result is available in this blocked build."
}
