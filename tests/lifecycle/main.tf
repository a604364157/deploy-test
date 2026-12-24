
terraform {
  required_version = ">= 1.5.7"
  required_providers {
    volcenginecc = {
      source  = "volcengine/volcenginecc"
      version = "= 0.0.83"
    }
  }
}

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

module "remediation" {
  region                 = var.region
  cloud_control_endpoint = null
  source                 = "../.."
  account_id             = var.account_id
  target_resource_id     = var.target_resource_id
  unused_days            = var.unused_days
  principal_type         = var.principal_type
  user_name              = var.user_name
  target_access_key_ids  = var.target_access_key_ids
  management_mode        = var.management_mode
  remediation_strategy   = var.remediation_strategy
}

output "selected_strategy" {
  value = module.remediation.selected_strategy
}

output "principal_type" {
  value = module.remediation.principal_type
}

output "requested_access_key_ids" {
  value = module.remediation.requested_access_key_ids
}

output "managed_access_key_ids" {
  value = module.remediation.managed_access_key_ids
}
