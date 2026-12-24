variable "region" {
  description = "Provider region for the execution environment."
  type        = string
}

variable "import_ids" {
  description = "Caller-only map from unbound AK IDs to the matching literal import IDs."
  type        = map(string)
  default     = {}
}

variable "account_id" {
  description = "Owning account ID."
  type        = string
}

variable "target_resource_id" {
  description = "Config audit parent ID."
  type        = string
}

variable "unused_days" {
  description = "Actual threshold from the installed Config rule."
  type        = number
}

variable "principal_type" {
  description = "Identity type: account or user. Do not switch an existing stack."
  type        = string
}

variable "user_name" {
  description = "Verified IAM UserName for user only."
  type        = string
  default     = null
}

variable "target_access_key_ids" {
  description = "Approved existing targets and retained managed key IDs."
  type        = set(string)
}

variable "management_mode" {
  description = "adopt or current_state."
  type        = string
}

variable "remediation_strategy" {
  description = "The only allowed strategy is disable."
  type        = string
  default     = "disable"
}
