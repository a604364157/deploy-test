variable "region" {
  description = "Provider region of the target ECS; null uses VOLCENGINE_REGION."
  type        = string
  default     = null
}

variable "cloud_control_endpoint" {
  description = "Cloud Control endpoint. Defaults to BOE for direct root deployment; null leaves endpoint selection to the provider."
  type        = string
  default     = "cloudcontrol.cn-guilin-boe.volcengineapi-test.com"
  validation {
    condition     = var.cloud_control_endpoint == null || try(length(trimspace(var.cloud_control_endpoint)) > 0 && trimspace(var.cloud_control_endpoint) == var.cloud_control_endpoint, false)
    error_message = "cloud_control_endpoint must be null or a nonempty endpoint without surrounding whitespace."
  }
}

variable "remediation_strategy" {
  description = "Fixed remediation strategy; only create_and_bind is allowed."
  type        = string
  default     = "create_and_bind"
  nullable    = false
  validation {
    condition     = var.remediation_strategy == "create_and_bind"
    error_message = "remediation_strategy must be create_and_bind."
  }
}

variable "deployment_phase" {
  description = "Execution step of create_and_bind. Use allocate once, then bind in the same State. Never restart allocate after the EIP is recorded."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["allocate", "bind"], var.deployment_phase)
    error_message = "deployment_phase must be allocate or bind."
  }
}

variable "target_resource_id" {
  description = "Original ECS ID. The caller keeps this ID fixed for the lifetime of the stack."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^i-[A-Za-z0-9]+$", var.target_resource_id))
    error_message = "target_resource_id must be a nonempty ECS instance ID beginning with i-."
  }
}

variable "bandwidth_mbps" {
  description = "Integer bandwidth in Mbps: 1–500 for pay_by_bandwidth or 1–200 for pay_by_traffic."
  type        = number
  nullable    = false
  validation {
    condition     = var.bandwidth_mbps >= 1 && var.bandwidth_mbps <= 500 && floor(var.bandwidth_mbps) == var.bandwidth_mbps
    error_message = "bandwidth_mbps must be an integer between 1 and 500."
  }
}

variable "billing_mode" {
  description = "Pay-as-you-go billing: pay_by_bandwidth or pay_by_traffic."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["pay_by_bandwidth", "pay_by_traffic"], var.billing_mode)
    error_message = "billing_mode must be pay_by_bandwidth or pay_by_traffic."
  }
}

variable "project_name" {
  description = "Verified project name. Changing the project can replace the EIP; the caller rejects replacement."
  type        = string
  nullable    = false
  validation {
    condition     = length(var.project_name) > 0 && trimspace(var.project_name) == var.project_name
    error_message = "project_name must be nonempty with no surrounding spaces."
  }
}

variable "eip_name" {
  description = "Optional EIP name. Omit it for the cloud default; otherwise use a letter or Chinese character first, followed by letters, digits, Chinese characters, periods, underscores or hyphens."
  type        = string
  default     = null
  validation {
    condition     = var.eip_name == null || can(regex("^[A-Za-z\\p{Han}][A-Za-z0-9\\p{Han}._-]{0,127}$", var.eip_name))
    error_message = "eip_name must be null or meet the documented name restrictions."
  }
}

variable "tags" {
  description = "Optional EIP tags; do not use volc: or sys: reserved prefixes."
  type        = map(string)
  default     = {}
  nullable    = false
  validation {
    condition = alltrue([for key, value in var.tags :
      length(trimspace(key)) > 0 && length(key) <= 128 &&
      !startswith(lower(key), "volc:") && !startswith(lower(key), "sys:") &&
      try(length(value) <= 256, false)
    ])
    error_message = "Tags require nonblank keys up to 128 characters, no reserved prefixes, and non-null values up to 256 characters."
  }
}
