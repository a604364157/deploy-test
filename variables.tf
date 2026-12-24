variable "cloud_control_endpoint" {
  description = "Cloud Control endpoint for this deployment. Set null to use the Provider default."
  type        = string
  default     = "cloudcontrol.cn-guilin-boe.volcengineapi-test.com"
}

variable "region" {
  description = "Provider region override; null uses the execution environment."
  type        = string
  default     = null
}

variable "remediation_strategy" {
  description = "Fixed remediation mode: disable."
  type        = string
  default     = "disable"
  nullable    = false
  validation {
    condition     = var.remediation_strategy == "disable"
    error_message = "Only the disable strategy is allowed."
  }
}

variable "principal_type" {
  description = "Identity type: account or user. One persistent stack manages only one identity."
  type        = string
  validation {
    condition     = contains(["account", "user"], var.principal_type)
    error_message = "principal_type must be account or user."
  }
}

variable "account_id" {
  description = "Verified owning account ID."
  type        = string
  validation {
    condition     = try(trimspace(var.account_id) != "", false)
    error_message = "account_id is required."
  }
}

variable "target_resource_id" {
  description = "Config audit parent ID, not an access key import ID."
  type        = string
  validation {
    condition     = try(trimspace(var.target_resource_id) != "", false)
    error_message = "target_resource_id is required."
  }
}

variable "user_name" {
  description = "Resolved IAM UserName for principal_type=user; null for accounts."
  type        = string
  default     = null
}

variable "target_access_key_ids" {
  description = "Approved existing AK IDs. Retain already managed IDs across repeat events."
  type        = set(string)
  validation {
    condition     = try(length(var.target_access_key_ids) > 0 && alltrue([for id in var.target_access_key_ids : can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", id))]), false)
    error_message = "Provide a nonempty target set with a valid ID for each access key."
  }
}

variable "unused_days" {
  description = "Actual positive integer threshold from the installed Config rule."
  type        = number
  validation {
    condition     = try(var.unused_days > 0 && floor(var.unused_days) == var.unused_days, false)
    error_message = "unused_days must be a positive integer."
  }
}

variable "management_mode" {
  description = "adopt for initially unbound keys, current_state when all keys are already bound at these addresses."
  type        = string
  validation {
    condition     = contains(["adopt", "current_state"], var.management_mode)
    error_message = "management_mode must be adopt or current_state."
  }
}
