# S01 生成与验证记录

Release status: `pending-cloud-validation`

| 层级 | 状态 |
|---|---|
| 需求 | 原始审计谓词与输入保持不变。用户授权将实现换为 `volcengine/volcengine` 0.0.196。 |
| Provider | 已在固定版本离线核对 `volcengine_iam_policy` 与 `volcengine_iam_user_policy_attachment` 的 Schema 和源码。详见 [Provider 证据](provider-evidence.md)。 |
| 模板静态验证 | `static-validated`：Terraform 1.5.7 在无外网环境完成格式检查、四个目录的 init/validate、六个正例和十个反例 Plan。已有方式只计划一条绑定，新建方式计划策略和绑定，均无原用户变更。 |
| Import | 正常修正不需要导入原用户、策略或关联。 |
| InfraManager / Config | `deployment-pending`：两份测试 Rego 仍指向 `/examples/complete`。新版不含子模块；需在 InfraManager 重试安装和 Plan，平台仍须能加载 Provider、映射事件并复用持久 State。 |
| 新版验证范围 | 本次独立模板仅做离线验证，未在云端执行新版 Apply 或 Destroy。旧版的 BOE 生命周期结果不作为新版平台执行证据。 |

原始 inputs 指纹匹配；测试 Rego 的 18 个合规用例均通过，且不产生部署任务。

获授权后，用专用测试用户依次验证：已有 System/Custom 策略绑定、新建并绑定、原用户和其他关联保持、绑定失败后在原 State 重试、第二次正常 Plan 无变化。IAM 读回确认目标直接绑定后，重新采集原用户并用相同 Config 规则版本验收。最后只解绑本栈关联，确认无外部使用后清理本栈创建的策略。
