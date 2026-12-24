variable "region" {
  type        = string
  description = "Region of the existing ECS and new EIP."
  nullable    = false
}

variable "remediation_strategy" {
  type        = string
  description = "Fixed remediation strategy."
  default     = "create_and_bind"
  nullable    = false
}

variable "deployment_phase" {
  type        = string
  description = "Required. Run allocate, then set bind after State is saved."
  nullable    = false
}

variable "target_resource_id" {
  type        = string
  description = "Required. Existing ECS ID; keep it fixed for the stack."
  nullable    = false
}

variable "bandwidth_mbps" {
  type        = number
  description = "Required. Integer: 1–500 for bandwidth or 1–200 for traffic."
  nullable    = false
}

variable "billing_mode" {
  type        = string
  description = "Required. pay_by_bandwidth or pay_by_traffic."
  nullable    = false
}

variable "project_name" {
  type        = string
  description = "Required. Verified project name; changes can cause replacement."
  nullable    = false
}

variable "eip_name" {
  type        = string
  description = "Optional. Omit to use the cloud-assigned name."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Optional. Tag keys cannot use volc: or sys: prefixes."
  default     = {}
  nullable    = false
}
