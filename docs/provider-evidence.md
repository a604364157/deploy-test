# S01 Provider 核验

本需求经授权改用 [`volcengine/volcengine` v0.0.196](https://github.com/volcengine/terraform-provider-volcengine/tree/v0.0.196)。模块目录沿用原名称。官方注明这个 Provider 已停止维护。本次用 Terraform 1.5.7 和实际发布二进制验证；darwin_arm64 ZIP 的 SHA-256 `700c427c4b64b340fd4d24d82f8efdedbd29e05b785e25ab101a7f2f350a90f0` 与 Terraform Registry 一致。

| 能力 | Provider 实现 |
|---|---|
| 直接绑定或清理 | [`volcengine_iam_user_policy_attachment`](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_user_policy_attachment)：用户名、策略名、System/Custom 类型必填且均会触发替换。Create 调 `AttachUserPolicy`，Read 调 `ListAttachedUserPolicies` 并按名称和类型匹配，Delete 用同一组标识调用 `DetachUserPolicy`。Provider ID 和导入 ID 为 `UserName:PolicyName:PolicyType`。 |
| 新建 Custom 策略 | [`volcengine_iam_policy`](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_policy)：策略名与文档必填、描述可选、类型由服务返回。源码中 Create 调 `CreatePolicy`，Read 调 `ListPolicies`，Update 调 `UpdatePolicy`，Delete 调 `DeletePolicy`。Provider ID 为策略名。 |
| 移除原用户接管 | 两种方式都没有 IAM User resource，既不导入原用户，也不改 `User.Policies` 集合。已存在的策略只用其名称和类型。 |

[直接关联源码](https://github.com/volcengine/terraform-provider-volcengine/tree/v0.0.196/volcengine/iam/iam_user_policy_attachment)和[策略源码](https://github.com/volcengine/terraform-provider-volcengine/tree/v0.0.196/volcengine/iam/iam_policy)均为对应发布 Tag。关联读回实现只调用一次列表接口，没有显式分页；验证时要核对能否读到目标。实际账号的 IAM 权限、回读、失败重试及 Config 采集结果需要真实云验证。
