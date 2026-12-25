variable "region" {
  description = "Region of the original ECS and the new EIPs."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)+$", var.region))
    error_message = "region must be a nonempty region code, without whitespace."
  }
}

variable "remediation_strategy" {
  description = "Fixed remediation strategy. Only create_and_bind is supported."
  type        = string
  default     = "create_and_bind"
  nullable    = false
  validation {
    condition     = var.remediation_strategy == "create_and_bind"
    error_message = "remediation_strategy must be create_and_bind."
  }
}

variable "deployment_phase" {
  description = "Execution stage of the same strategy: allocate first, then bind in the same State. Keep bind after success."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["allocate", "bind"], var.deployment_phase)
    error_message = "deployment_phase must be allocate or bind."
  }
}

variable "target_resource_id" {
  description = "ID of the existing ECS instance, verified by the caller."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^i-[a-zA-Z0-9]+$", var.target_resource_id))
    error_message = "target_resource_id must be a nonempty ECS instance ID starting with i-."
  }
}

variable "binding_targets" {
  description = "Frozen endpoint map sized to the initial verified shortfall (zero, one or two). Retain the same keys and values on retries."
  type = map(object({
    instance_type      = string
    instance_id        = string
    private_ip_address = string
  }))
  nullable = false
  validation {
    condition = length(var.binding_targets) <= 2 && alltrue([
      for key, target in var.binding_targets : try(
        can(regex("^[a-z][a-z0-9_-]{0,63}$", key)) &&
        contains(["EcsInstance", "NetworkInterface"], target.instance_type) &&
        can(regex(target.instance_type == "EcsInstance" ? "^i-[a-zA-Z0-9]+$" : "^eni-[a-zA-Z0-9]+$", target.instance_id)) &&
        can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", target.private_ip_address)) &&
        cidrhost("${target.private_ip_address}/32", 0) == target.private_ip_address,
        false
      )
    ])
    error_message = "Provide at most two stable endpoint keys with valid instance types, IDs and canonical IPv4 addresses."
  }
  validation {
    condition     = try(length(toset([for target in var.binding_targets : target.private_ip_address])) == length(var.binding_targets), false)
    error_message = "Each binding target must use a different private IPv4 address."
  }
}

variable "bandwidth_mbps" {
  description = "Integer EIP bandwidth in Mbps: 1–500 by bandwidth or 1–200 by traffic."
  type        = number
  nullable    = false
  validation {
    condition     = floor(var.bandwidth_mbps) == var.bandwidth_mbps && var.bandwidth_mbps >= 1 && var.bandwidth_mbps <= 500
    error_message = "bandwidth_mbps must be an integer between 1 and 500."
  }
}

variable "billing_mode" {
  description = "On-demand billing: pay_by_bandwidth or pay_by_traffic."
  type        = string
  nullable    = false
  validation {
    condition     = contains(["pay_by_bandwidth", "pay_by_traffic"], var.billing_mode)
    error_message = "billing_mode must be pay_by_bandwidth or pay_by_traffic."
  }
}

variable "project_name" {
  description = "Existing EIP project name, verified against the target and deployment identity before allocation."
  type        = string
  nullable    = false
  validation {
    condition     = trimspace(var.project_name) != "" && var.project_name == trimspace(var.project_name)
    error_message = "project_name must be nonempty without surrounding whitespace."
  }
}

variable "eip_name" {
  description = "Optional EIP name; omit to use the service default. Names are not deduplication keys."
  type        = string
  default     = null
  validation {
    condition     = var.eip_name == null ? true : can(regex("^[\\p{L}\\p{N}][\\p{L}\\p{N}._-]{0,127}$", var.eip_name))
    error_message = "eip_name must contain 1–128 supported characters and start with a letter or number."
  }
}

variable "tags" {
  description = "Optional tags for newly allocated EIPs. Reserved key prefixes are rejected."
  type        = map(string)
  default     = {}
  nullable    = false
  validation {
    condition = length(var.tags) <= 20 && alltrue([
      for key, value in var.tags :
      try(length(key) >= 1 && length(key) <= 128 && trimspace(key) == key &&
        length(value) <= 256 &&
      !can(regex("^(volc|sys|aws):", lower(key))), false)
    ])
    error_message = "Provide at most 20 tags, with nonblank keys up to 128 characters, values up to 256 characters and no reserved prefix."
  }
}
