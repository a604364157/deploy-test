locals {
  # 与导入准备工具使用的规范输入保持一致。
  target_access_key_ids = [var.target_access_key_id]
}

module "remediation" {
  region                 = var.region
  cloud_control_endpoint = null
  source                 = "terraform-volcenginecc-modules/idle-access-key-cleanup/volcenginecc"
  version                = "1.0.0"
  account_id             = var.account_id
  target_resource_id     = var.target_resource_id
  unused_days            = var.unused_days
  principal_type         = "account"
  management_mode        = "adopt"
  target_access_key_ids  = local.target_access_key_ids
}
