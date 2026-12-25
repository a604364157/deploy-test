# S01 生成与验证记录

Release status: `provider-blocked`

| 层级 | 状态 | 依据 |
|---|---|---|
| 需求 | `ready-for-generation` | 两种 core 保留；原规则只检查数组内存在 Policy 类型关系，不检查 ID、RelationType、策略身份或权限。只有组关系不合规。 |
| Provider：`attach_existing` | `provider-blocked` | 无独立关系资源，User.Policies 的整组更新无法保证只追加及原用户完整保持。 |
| Provider：`create_and_attach` | `provider-blocked` | Policy Create 不具备可证实的绑定步骤；两阶段需先确证全局绑定、回读、失败重试及解绑。 |
| Module 静态 | 审查版检查通过；整仓保持 `provider-blocked` | 交付两方式的接口和主动拒绝写入的审查代码。没有成功 Plan 或可 Apply 的 Terraform 产物，也没有可验证的云资源生命周期。 |
| 1.5.7 import / InfraManager | `deployment-pending` | ID 和字面量生成已核验；在 InfraManager 准备及实际导入仍未验证。 |
| 部署、复审、发布 | `deployment-pending`／未执行 | 真实事件参数映射、账号、授权、版本和持久 State 由接入方确认。没有创建云对象，因此无云端清理。 |

`tests/lifecycle` 用真实 Module 入口验证两种方式在写前停止及选中分支校验；不造 State 或假资源。`scripts/validate.sh` 在隔离网络和空运行环境中执行 Terraform 1.5.7 的格式、初始化、静态校验及预期拒绝的计划。Provider 注册、字段、import ID 和限制见 [Provider 证据](provider-evidence.md)。OPA 合成用例只验证原规则语义。

本次执行环境为 macOS arm64。`fmt -check -recursive`、四个 root 的 `init -backend=false` / `validate`、两种方式的 16 个离线拒绝用例、导入预览拒绝用例、Terraform 1.5.7 的预览 HCL 语法检查、`bash -n` 和六份 README 的目录与概述检查均通过。五项源文件指纹与清单一致，JSON 内的 Rego 与原文件逐字节一致，OPA strict 和 18/18 用例通过。未运行远端 CI 和发布门禁，也未执行任何真实云 Plan、Apply 或 Destroy。

后续获授权后，在同一持久栈和专用 IAM 用户下执行：

| 阶段 | 通过条件 |
|---|---|
| 计划和接管 | 验证 ID 到同账号 UserName 的映射、原始配置及所有直接策略基线、归属与计划地址。两种已有策略类型分别验证；不得出现原用户 create/replace/destroy、无关策略或配置差异；接管后只追加目标。 |
| 新建及失败重试 | 使用客户明确提供的完整权限 JSON。先保存实际策略 ID 与 State，再对原用户测试真实直接绑定；注入可恢复的绑定失败，确认同 ID 重试；同名外部冲突停止。 |
| 原用户与直接绑定 | IAM 官方读接口确认同一 UserId 和原配置、其他授权保持，目标策略名和类型出现在原用户的直接授权中。在原 State 上第二次正常 Plan 无变化。 |
| 重复事件及切换 | 重复、合规、采集延迟或停用事件不新建栈或撤销绑定。未获批准的方式、用户、策略身份变化在写前拒绝。 |
| Config 再审计 | 触发原用户真实重新采集；同一发布版本的原 Rego 返回合规，收集目标策略关联。不能用合成关系、用户组或 Apply 退出码充当证据。 |
| 清理与退出 | 先核实归属和外部使用，再仅解除本栈绑定、释放本栈新建策略；核对原用户、已有策略、其他授权以及 State 移交无变化。 |
