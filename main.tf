locals {
  identity = merge({
    principal_type     = var.principal_type
    account_id         = var.account_id
    target_resource_id = var.target_resource_id
  }, var.principal_type == "user" ? { user_name = var.user_name } : {})
}

resource "terraform_data" "identity" {
  input = local.identity

  lifecycle {
    ignore_changes  = [input]
    prevent_destroy = true

    precondition {
      condition     = var.principal_type != "user" || try(trimspace(var.user_name) != "" && trimspace(var.user_name) == var.user_name, false)
      error_message = "user_name is required for user and must not have surrounding whitespace."
    }
    precondition {
      condition     = var.principal_type != "account" || var.user_name == null
      error_message = "user_name must be null for account."
    }
  }
}

resource "volcenginecc_iam_accesskey" "existing" {
  for_each  = var.target_access_key_ids
  user_name = var.principal_type == "user" ? var.user_name : null
  status    = "inactive"

  lifecycle {
    prevent_destroy = true

    precondition {
      condition     = terraform_data.identity.input == local.identity
      error_message = "A persistent stack cannot switch identities."
    }
    postcondition {
      condition = (
        self.id == each.key && self.access_key_id == each.key &&
        (var.principal_type != "user" || self.user_name == var.user_name)
      )
      error_message = "Provider read-back must identify the same existing access key and, for a child user, the expected user_name."
    }
  }
}
