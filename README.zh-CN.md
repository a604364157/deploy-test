# terraform-volcenginecc-iam-user-policy-binding

S01 子用户策略绑定 · 直接绑定。

## 1. 概述（Overview）

此模块定义了两种为现有 IAM 子用户直接授权的方式：绑定已有策略，或新建自定义策略后绑定。模块只管理直接关联以及所选方式新建的策略，原用户继续由原管理方维护。

## 2. 用法（Usage）

以下是已有策略入口的配置形状。先为调用方配置地域、运行凭据和持久 State。使用已经核对账号与用户名的执行身份，并审阅 Plan。

```hcl
module "remediation" {
  source               = "../.."
  remediation_strategy = "attach_existing"
  target_resource_id   = var.target_resource_id
  target_user_name     = var.target_user_name
  existing_policy_name = var.existing_policy_name
  existing_policy_type = var.existing_policy_type
}
```

```hcl
provider "volcengine" {
  region = var.region
}
```

## 3. 示例（Examples）

- basic：已有策略方式。
- complete：两种入口和各自的参数示例。

InfraManager 的 `config_file_path` 请设为 `/examples/complete`。两个示例都可单独作为模板，不需要二次下载模块；执行环境仍须能安装固定版本的 Provider。已有栈复用同一份 State，`moved` 块将原子模块资源迁至新地址。

## 4. 版本要求（Requirements）

| 名称 | 版本 |
|---|---|
| Terraform | `>= 1.5.7`（验证 1.5.7） |
| volcengine/volcengine | `= 0.0.196` |

## 5. Providers（Providers）

| 名称 | 来源 |
|---|---|
| volcengine | `volcengine/volcengine` |

## 6. 资源（Resources）

| 模式 | 类型 | 名称 |
|---|---|---|
| attach_existing / create_and_attach | Resource | [volcengine_iam_user_policy_attachment.target](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_user_policy_attachment) |
| create_and_attach | Resource | [volcengine_iam_policy.custom[0]](https://registry.terraform.io/providers/volcengine/volcengine/0.0.196/docs/resources/iam_policy) |

## 7. 输入（Inputs）

| 名称 | 类型 | 默认值 | 创建模式下是否必填 | 说明 |
|---|---|---|---|---|
| `remediation_strategy` | string | — | 是 | 两种方式显式选一，无默认值。 |
| `target_resource_id` | string | — | 是 | 原审计标识。 |
| `target_user_name` | string | — | 是 | 同账号下已核验的 IAM UserName。 |
| `existing_policy_name` | string | `null` | 否 | 客户选定的已有策略名。 |
| `existing_policy_type` | string | `null` | 否 | `System` 或 `Custom`。 |
| `custom_policy_name` | string | `null` | 是 | 客户提供的固定策略名。 |
| `custom_policy_document` | string (sensitive) | `null` | 是 | 完整 IAM JSON，最多 6144 字符；敏感。 |
| `custom_policy_description` | string | `null` | 否 | 可选描述，最多 128 字符。 |

## 8. 输出（Outputs）

| 名称 | 类型 | 说明 |
|---|---|---|
| `target_resource_id` | string | 原审计标识。 |
| `target_user_name` | string | 请求绑定的用户名。 |
| `selected_policy_name` | string | 选中的策略名称。 |
| `selected_policy_type` | string | 选中的策略类型，新建固定为 Custom。 |
| `remediation_strategy` | string | 选定的修正方式。 |
| `managed_policy_id` | string / null | 本栈新建策略的 ID；绑定已有策略时为空。 |
| `attachment_result` | object / null | 直接绑定的用户、策略名、类型和 Provider 关联 ID。 |

## 9. 其他说明（Notes）

- 由接入方确认真实账号、审计对象与 UserName、客户授权和 State 路由；整数 UserId 不能直接作为用户名或 import ID。
- 复用同一持久栈及首次方式、用户和策略身份；已合规与停用时保留配置和资源。切换方式或策略身份须走独立迁移流程。尚未执行真实云验证。
- 未选方式参数可空，也不会触发查询或写入。模块没有默认授权，策略 JSON 不作为输出。
- 原用户和已有策略始终保留。使用 [Provider 证据](docs/provider-evidence.md) 和 [生命周期验证记录](docs/real-cloud-validation.md) 查看验收范围。

- Provider 已停止维护；本模块固定版本 `0.0.196`，应先在测试账号验证。新建模式只接受调用方提供的策略文档。
