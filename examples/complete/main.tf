module "remediation" {
  region                 = var.region
  cloud_control_endpoint = null
  source                 = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"
  version                = "1.0.0"
  account_id             = var.account_id
  target_resource_id     = var.target_resource_id
  unused_days            = var.unused_days
  principal_type         = var.principal_type
  user_name              = var.user_name
  target_access_key_ids  = var.target_access_key_ids
  management_mode        = var.management_mode
  remediation_strategy   = var.remediation_strategy
}
