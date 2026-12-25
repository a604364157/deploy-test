locals {
  existing = var.remediation_strategy == "attach_existing"
  name     = local.existing ? var.existing_policy_name : one(volcengine_iam_policy.custom[*].policy_name)
  type     = local.existing ? var.existing_policy_type : "Custom"
}

resource "volcengine_iam_policy" "custom" {
  count = local.existing ? 0 : 1

  policy_name     = var.custom_policy_name
  policy_document = var.custom_policy_document
  description     = var.custom_policy_description

  lifecycle {
    precondition {
      condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", var.custom_policy_name))
      error_message = "create_and_attach requires a valid custom_policy_name (1 to 64 characters)."
    }
    precondition {
      condition = try(
        length(var.custom_policy_document) <= 6144 &&
        startswith(jsonencode(jsondecode(var.custom_policy_document).Statement), "[") &&
        length(jsondecode(var.custom_policy_document).Statement) > 0,
        false
      )
      error_message = "create_and_attach requires IAM policy JSON up to 6144 characters with a nonempty Statement array."
    }
    precondition {
      condition     = var.custom_policy_description == null ? true : length(var.custom_policy_description) <= 128
      error_message = "custom_policy_description must not exceed 128 characters."
    }
  }
}

resource "volcengine_iam_user_policy_attachment" "target" {
  user_name   = var.target_user_name
  policy_name = local.name
  policy_type = local.type

  lifecycle {
    precondition {
      condition     = local.existing ? can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", var.existing_policy_name)) : true
      error_message = "attach_existing requires a valid existing_policy_name (1 to 64 characters)."
    }
    precondition {
      condition     = local.existing ? try(contains(["System", "Custom"], var.existing_policy_type), false) : true
      error_message = "attach_existing requires existing_policy_type = System or Custom."
    }
  }
}
