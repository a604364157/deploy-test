variable "region" {
  description = "Provider region configured by the caller."
  type        = string
  default     = "cn-guilin-boe"
  nullable    = false
}

variable "target_resource_id" {
  description = "Runtime input passed to the remediation module."
  type        = string
  nullable    = false
}

variable "target_user_name" {
  description = "Runtime input passed to the remediation module."
  type        = string
  nullable    = false
}

variable "existing_policy_name" {
  description = "Runtime input passed to the remediation module."
  type        = string
  default     = null
}

variable "existing_policy_type" {
  description = "Runtime input passed to the remediation module."
  type        = string
  default     = null
}
