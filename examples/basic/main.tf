resource "volcengine_iam_user_policy_attachment" "target" {
  user_name   = var.target_user_name
  policy_name = var.existing_policy_name
  policy_type = var.existing_policy_type

  lifecycle {
    precondition {
      condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", var.existing_policy_name))
      error_message = "attach_existing requires a valid existing_policy_name (1 to 64 characters)."
    }
    precondition {
      condition     = try(contains(["System", "Custom"], var.existing_policy_type), false)
      error_message = "attach_existing requires existing_policy_type = System or Custom."
    }
  }
}
