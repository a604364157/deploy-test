# 接管、持久 State 与安全退出

当前两个方式都在 Plan 阶段停止；以下流程是解除 Provider 阻断后要验证的接入约定。当前 Module 没有声明 User 或 Policy，不能将预览 HCL 放进当前 examples 的活动配置。

| 已核验的归属 | User.Policies 候选路径 |
|---|---|
| 未纳管 | 先核对账号和审计对象，确认 `UserName` 与实际 Provider ID 一致。只在确认完整配置和目标地址、证明保持性后，由实际 root 在 Plan 前生成字面量 `import`，先验证原对象导入及读回，再批准只追加绑定的计划。 |
| 当前 State 已纳管 | 由现有工程及其原地址更新；不渲染 import，不新声明用户。 |
| 其他 State 已纳管／归属不明 | 停止。先协调唯一管理方；不要启动第二个栈。 |
| 新建策略的策略侧候选 | 不导入原 User 或已有 Policy。遇到同名外部策略停止，禁止接管；只有本栈确实创建并持久化的 Policy 才能在绑定失败后重试。 |

接入方可预览 Terraform 1.5.7 需要的 root 字面量块。下列用户名和地址是合成样例；`--verified-*` 代表接入方独立核验的数据，工具本身不查询云或 State。

```shell
python3 scripts/preview-user-import.py --preview --strategy attach_existing \
  --ownership unmanaged \
  --user-name offline-user --verified-user-name offline-user --import-id offline-user \
  --address 'module.remediation.volcenginecc_iam_user.target["verified"]' \
  --verified-address 'module.remediation.volcenginecc_iam_user.target["verified"]'
```

模板位于 `examples/complete/import-user.hcl.tmpl`；工具仅输出 stdout，为每个对象生成独立字面量块，不接受变量、`for_each`、整数审计 UserId、与真实映射不符的地址或不明归属。Terraform 1.5.7 和 InfraManager 的实际配置准备、导入和 State 写入尚未联动验证。

以账号、原审计对象和修正能力路由唯一持久栈。接入方保存首次方式、用户名、策略名和类型及资源 key，审核计划后才允许首次写入。重复事件、暂时采集不到关联和合规后的事件都复用同一栈，保持配置和已管理对象。方式、用户、策略身份不能直接更新，文档变更需要单独授权。同名冲突、State 丢失或绑定归属不明时先停止，读取状态确认后再恢复。

停用默认保留。已纳管的原用户应先停自动修正，保留配置并协调原管理者，在持有 State 锁并备份后，使用经授权验证的 Terraform 1.5.7 State 移交流程，确认计划不会重建或删除原用户。清理新建策略前确认没有外部使用，先解除且复查仅属本栈的绑定，再删除本栈创建的策略；若原规则会恢复不合规，要单独记录。原用户、已有策略、其他绑定不在删除范围。
