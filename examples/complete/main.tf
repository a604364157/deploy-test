provider "volcengine" {
  region = var.region
}

module "remediation" {
  source                    = "git::https://github.com/a604364157/deploy-test.git?ref=b064ab99b9d29012185cf1871ac9fd9105680477"
  target_resource_id        = var.target_resource_id
  target_user_name          = var.target_user_name
  existing_policy_name      = var.existing_policy_name
  existing_policy_type      = var.existing_policy_type
  remediation_strategy      = var.remediation_strategy
  custom_policy_name        = var.custom_policy_name
  custom_policy_document    = var.custom_policy_document
  custom_policy_description = var.custom_policy_description
}
