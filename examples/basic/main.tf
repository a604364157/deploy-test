provider "volcenginecc" {
  region = var.region
}

module "remediation" {
  source = "../.."

  deployment_phase     = var.deployment_phase
  target_resource_id   = var.target_resource_id
  binding_targets      = var.binding_targets
  bandwidth_mbps       = var.bandwidth_mbps
  billing_mode         = var.billing_mode
  project_name         = var.project_name
  remediation_strategy = var.remediation_strategy
  eip_name             = var.eip_name
  tags                 = var.tags
}
