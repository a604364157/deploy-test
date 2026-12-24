module "remediation" {
  source  = "terraform-volcenginecc-modules/ecs-instance-eip-binding/volcenginecc"
  version = "1.0.0"

  region                 = var.region
  cloud_control_endpoint = null
  remediation_strategy   = var.remediation_strategy
  deployment_phase       = var.deployment_phase
  target_resource_id     = var.target_resource_id
  bandwidth_mbps         = var.bandwidth_mbps
  billing_mode           = var.billing_mode
  project_name           = var.project_name
  eip_name               = var.eip_name
  tags                   = var.tags
}
