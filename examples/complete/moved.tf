moved {
  from = module.remediation.volcengine_iam_user_policy_attachment.target
  to   = volcengine_iam_user_policy_attachment.target
}

moved {
  from = module.remediation.volcengine_iam_policy.custom
  to   = volcengine_iam_policy.custom
}
