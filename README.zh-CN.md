# terraform-volcenginecc-iam-user-policy-binding

S01 子用户策略绑定 · Provider 阻断审查版。

## 1. 概述（Overview）

此模块定义了两种为现有 IAM 子用户直接授权的方式：绑定已有策略，或新建自定义策略后绑定。当前 Provider 路径未满足原用户保护与绑定回读要求，两种方式都会在计划阶段停止。

## 2. 用法（Usage）

以下是已有策略入口的配置形状。先为调用方配置地域、运行凭据和持久 State。当前执行 `plan` 会返回 `provider-blocked`。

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
provider "volcenginecc" {
  region = var.region
}
```

## 3. 示例（Examples）

- basic：已有策略方式。
- complete：两种入口、接管准备及退出流程。

## 4. 版本要求（Requirements）

| 名称 | 版本 |
|---|---|
| Terraform | `>= 1.5.7`（验证 1.5.7） |
| volcengine/volcenginecc | `= 0.0.84` |

## 5. Providers（Providers）

| 名称 | 来源 |
|---|---|
| volcenginecc | `volcengine/volcenginecc` |

## 6. 资源（Resources）

| 模式 | 类型 | 名称 |
|---|---|---|
| — | — | 当前未声明云资源或数据源。 |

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
| `remediation_strategy` | string | 请求的方式；两种方式均被阻断。 |
| `managed_policy_id` | string / null | 当前无新建策略，值为空。 |
| `attachment_result` | object / null | 当前无绑定结果，值为空。 |

## 9. 其他说明（Notes）

- 由接入方确认真实账号、审计对象与 UserName、客户授权和 State 路由；整数 UserId 不能直接作为用户名或 import ID。
- 复用同一持久栈及首次方式、用户和策略身份；已合规与停用时保留配置和资源。切换方式或策略身份须走独立迁移流程。当前没有可执行的云端生命周期。
- 未选方式参数可空，也不会触发查询或写入。模块没有默认授权，策略 JSON 不作为输出。
- 原用户和已有策略始终保留。使用 [Provider 证据](docs/provider-evidence.md) 和 [生命周期验证记录](docs/real-cloud-validation.md) 核对解除阻断的条件。
