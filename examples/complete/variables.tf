variable "region" {
  description = "Provider region configured by the caller."
  type        = string
  default     = "cn-guilin-boe"
  nullable    = false
}

variable "cloud_control_endpoint" {
  description = "Cloud Control endpoint accepted from InfraManager. The legacy IAM Provider does not use it."
  type        = string
  default     = "cloudcontrol.cn-guilin-boe.volcengineapi-test.com"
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

variable "remediation_strategy" {
  description = "Runtime input passed to the remediation module."
  type        = string
  nullable    = false
}

variable "custom_policy_name" {
  description = "Runtime input passed to the remediation module."
  type        = string
  default     = null
}

variable "custom_policy_document" {
  description = "Runtime input passed to the remediation module."
  type        = string
  sensitive   = true
  default     = null
}

variable "custom_policy_description" {
  description = "Runtime input passed to the remediation module."
  type        = string
  default     = null
}
