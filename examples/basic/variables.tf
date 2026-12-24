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

variable "target_access_key_id" {
  description = "One existing, approved target key ID."
  type        = string
}
