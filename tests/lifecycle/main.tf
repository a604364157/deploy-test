provider "volcenginecc" {
  region = var.region
}

module "remediation" {
  source = "../.."

  remediation_strategy = var.remediation_strategy
  deployment_phase     = var.deployment_phase
  target_resource_id   = var.target_resource_id
  bandwidth_mbps       = var.bandwidth_mbps
  billing_mode         = var.billing_mode
  project_name         = var.project_name
  eip_name             = var.eip_name
  tags                 = var.tags
}
