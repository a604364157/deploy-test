# S01 Provider 核验

验证版本为已发布的 [`volcengine/volcenginecc` v0.0.84](https://github.com/volcengine/terraform-provider-volcenginecc/releases/tag/v0.0.84)，源码提交 `9d015598ce335003267b6b3f9601fddcabc17f69`。Terraform 1.5.7 对 v0.0.60 和 v0.0.84 两个本地发布二进制执行 `init -backend=false`、`providers schema -json`；两版均有 `volcenginecc_iam_user` 和 `volcenginecc_iam_policy`。v0.0.60 已有候选字段，但这只证明 Schema 下限；本仓库固定 `= 0.0.84`，没有宣告跨版本生命周期支持。

验证所用 darwin_arm64 发布压缩包 SHA-256：v0.0.60 `4ab0ac4ae65f55d746a2f4f01de148a5e321fd23d33db5c68a82979c853fa05a`；v0.0.84 `cbbe894fbb769057c368befc8b252f064168e318ba346eebdf15b81d5f605c57`。

| 分类 | 方式或能力 | 已证实 | 结论 |
|---|---|---|---|
| core | 独立用户策略关联 | v0.0.84 Provider 注册的 IAM 资源只有 `accesskey`、`allowed_ip_address`、`api_key`、`group`、`oauth_provider`、`oidc_provider`、`policy`、`project`、`role`、`saml_provider`、`user`；未发现其他命名空间的策略关联类型。v0.0.60 另少 `api_key`。 | 无独立关联的 CRUD 或 import 地址 |
| core | `attach_existing` | User 的 `policies` 是可更新的 Optional+Computed 无序 `set(object(...))`，含 `policy_name`、`policy_type`。Provider 声明 Read/List 及 Update 具有 `ListAttachedUserPolicies`/`AttachUserPolicy`/`DetachUserPolicy` 相关权限。 | `provider-blocked`：未证明只追加单条而不影响其他绑定及原用户完整配置 |
| core | `create_and_attach` | Policy 的 `policy_name`、`policy_type`、`policy_document` 必填；前两项触发替换。`policy_document` 不是 Provider 的只写字段，模块输入标记敏感。`policy_users` 是 Optional+Computed 无序集合；可写子字段只有 `name` 及 `policy_scope[].project_name`。 | `provider-blocked`：Create 不列绑定权限；两阶段 Update 候选尚缺全局绑定、集合稳定回读和失败重试证据 |
| complete | 条件接管 | User 的 import ID 为 `UserName`；Policy 的为 `PolicyName\|PolicyType`。仅准备 User 预览；已有外部 Policy 不导入，新建 Policy 不自动接管同名对象。 | 字面量生成经过本地核验；平台准备 `deployment-pending` |
| deferred | 云端权限、采集及移交 | 需要目标账号、原用户、客户范围和持久 State；Provider 的处理端不在本次离线核验范围内。 | 未执行 |

源码和行为依据：

- [User Terraform 资源文档](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/docs/resources/iam_user.md)、[生成 Schema](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/volcengine/iam/user_resource_gen.go)、[Provider 内置 Cloud Control Schema](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/service/cloudcontrol/schemas/Volcengine_IAM_User.json)：`user_name` 必填并触发 Replace，`user_id` 只读，LoginProfile.Password、Email、MobilePhone 在 Provider 内置 Schema 中列为 write-only。User 有一般性的 Create/Get/List/Update/Delete；对本规则只有原 User 的读操作及经保持性验证的原地址更新可接受。
- [Policy Terraform 资源文档](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/docs/resources/iam_policy.md)、[生成 Schema](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/volcengine/iam/policy_resource_gen.go)、[Provider 内置 Cloud Control Schema](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/service/cloudcontrol/schemas/Volcengine_IAM_Policy.json)：声明 Create/Get/List/Update/Delete。Create 只列 `CreatePolicy`、`GetPolicy`、`ListEntitiesForPolicy`；Attach/Detach（全局和项目）只在 Update 权限表。Provider 对 `policy_scope_type` 只有服务端属性映射，没有对应的可写字段。官方示例使用项目名 `default`，没有证明省略 scope 或使用空集合会产生可回读的账号级直接授权。
- [通用 CRUD 与 Import 实现](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/generic/resource.go)：`Create` 仅将计划序列化发送至 `CreateResource`，没有后续独立的绑定步骤；Create 报错路径可在设置 Policy ID 前返回，所以不能用一次 Create 保证“策略已创建、绑定失败时沿用 State”。两阶段（先 Create 并持久化，再 Update `policy_users`）可避免把创建和绑定放在同一 Provider 调用，但仍需证明 Update 的全局 scope、重试和空集合解绑。Read/Import 均通过 `GetResource` 获取属性，ImportState 直接透传 ID；格式见上方版本化资源文档。
- [集合合并](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/generic/merge_state_for_sets.go) 与 [通用 Update](https://github.com/volcengine/terraform-provider-volcenginecc/blob/v0.0.84/internal/generic/resource.go)：Provider 更新时重新读取远端，并用远端排序的可写集合作为 JSON Patch 基准，目标仍来自 Plan；没有原子追加绑定或对并发集合变化的冲突保护。这两种 IAM 资源都没有注册身份式集合处理。已有 State 的写入方可能在 Plan 后遇到新绑定；例如计划只保留 `A` 并加 `B`，而 Apply 前远端集合变为 `A,C`，目标补丁会把 `C` 排除。即使忽略无关配置，仍不能保证保留其他绑定。首次导入还涉及登录、安全配置、用户组、标签和 AccessKey 等状态；离线拿不到服务端处理和空集合/字段回读证据。

解除阻断的优先条件是发布可独立维护直接关联、具有增量读写及回读语义的 Provider 资源，并验证其 ID、解绑与唯一管理。继续核验现有路径时，已有策略方式需证明正确账号下原地址仅追加、远端完整保持及并发保护；新建方式需证明独立持久化后的 Policy Update 目标会产生真实全局直接授权，读回稳定，绑定失败后可在同一 State 继续，并可只解绑本栈关联。现有候选不能作为可部署模板。
