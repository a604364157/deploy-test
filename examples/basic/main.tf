provider "volcenginecc" {
  region = var.region
}

module "remediation" {
  source               = "../.."
  remediation_strategy = "attach_existing"
  target_resource_id   = var.target_resource_id
  target_user_name     = var.target_user_name
  existing_policy_name = var.existing_policy_name
  existing_policy_type = var.existing_policy_type
}
