locals {
  existing = var.remediation_strategy == "attach_existing"
  name     = local.existing ? var.existing_policy_name : var.custom_policy_name
  type     = local.existing ? var.existing_policy_type : "Custom"
  document = local.existing ? null : try(jsondecode(var.custom_policy_document), null)

  # 输出前置条件确保两个入口在 Plan 中明确失败，不声明任何 IAM 写资源。
  provider_blockers = {
    attach_existing   = "No independent attachment; safe User.Policies reconciliation is unproven."
    create_and_attach = "PolicyUsers does not have a verified create/update, global scope read-back and retry contract."
  }
  blocker = lookup(local.provider_blockers, var.remediation_strategy, null)
}
