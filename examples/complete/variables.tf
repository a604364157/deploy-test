variable "region" {
  description = "Provider region configured by the caller."
  type        = string
  default     = "cn-guilin-boe"
  nullable    = false
}

variable "iam_endpoint" {
  description = "Optional IAM service hostname, without a scheme or port. Defaults to the BOE gateway in cn-guilin-boe."
  type        = string
  default     = null

  validation {
    condition     = var.iam_endpoint == null ? true : can(regex("^[a-zA-Z0-9-]+(\\.[a-zA-Z0-9-]+)+$", var.iam_endpoint))
    error_message = "iam_endpoint must be a hostname without a scheme, port or path."
  }
}

variable "cloud_control_endpoint" {
  description = "Cloud Control endpoint accepted from InfraManager. The legacy IAM Provider does not use it."
  type        = string
  default     = "cloudcontrol.cn-guilin-boe.volcengineapi-test.com"
}

variable "remediation_strategy" {
  description = "Explicit runtime mode; there is no default."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["attach_existing", "create_and_attach"], var.remediation_strategy)
    error_message = "remediation_strategy must be attach_existing or create_and_attach."
  }
}

variable "target_resource_id" {
  description = "Original Config audit identifier, not the Provider import ID."
  type        = string
  nullable    = false

  validation {
    condition     = trimspace(var.target_resource_id) != ""
    error_message = "target_resource_id must not be blank."
  }
}

variable "target_user_name" {
  description = "Verified account-local UserName; do not supply the numeric UserId."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9_.@-]{1,64}$", var.target_user_name))
    error_message = "target_user_name must contain 1 to 64 valid IAM username characters."
  }
}

variable "existing_policy_name" {
  description = "Name of the customer-selected existing policy."
  type        = string
  default     = null
}

variable "existing_policy_type" {
  description = "Type of the existing policy: System or Custom."
  type        = string
  default     = null
}

variable "custom_policy_name" {
  description = "Fixed name of the new Custom policy."
  type        = string
  default     = null
}

variable "custom_policy_document" {
  description = "Complete customer-supplied IAM policy JSON."
  type        = string
  default     = null
  sensitive   = true
}

variable "custom_policy_description" {
  description = "Optional description of the new Custom policy."
  type        = string
  default     = null
}
