# COMPLETE 子用户权限策略绑定 示例

## 1. 概述

此示例通过同一个模块选择绑定已有策略，或使用客户权限 JSON 新建 Custom 策略后绑定，并说明何时需要准备接管与安全退出。

## 2. 用法

在本目录填入已核对的审计标识及用户名、Provider 地域和选中方式的参数。将运行凭据及持久 State 配置在调用方。当前可执行到 Plan，预期为 `provider-blocked`。

已有策略方式按已核验的归属决定复用地址、预览导入或拒绝冲突。新建方式填写 `custom_policy_name` 和完整 `custom_policy_document`。参阅 [接管与退出说明](../../docs/ownership.md)。

后续只有解除阻断并取得授权，才能依次执行以下步骤。Apply 后第二次正常 Plan 应无变化。任何含原用户的 State 必须先走移交流程，不能直接 Destroy。

```shell
terraform init
terraform plan
terraform apply
terraform plan
terraform destroy
```

## 3. 依赖要求

| 名称 | 版本 |
|---|---|
| Terraform | `>= 1.5.7`（验证 1.5.7） |
| volcengine/volcenginecc | `= 0.0.84` |

## 4. Providers

| 名称 | 来源 |
|---|---|
| volcenginecc | `volcengine/volcenginecc` |

## 5. 资源

| 名称 | 说明 |
|---|---|
| `module.remediation` | 可选两种模式 |

## 6. 输入

| 名称 | 说明 |
|---|---|
| `region` | 调用方配置的地域。 |
| `remediation_strategy` | 两种方式显式选一，无默认值。 |
| `target_resource_id` | 原审计标识。 |
| `target_user_name` | 同账号下已核验的 IAM UserName。 |
| `existing_policy_name` | 客户选定的已有策略名。 |
| `existing_policy_type` | `System` 或 `Custom`。 |
| `custom_policy_name` | 客户提供的固定策略名。 |
| `custom_policy_document` | 完整 IAM JSON，最多 6144 字符；敏感。 |
| `custom_policy_description` | 可选描述，最多 128 字符。 |

## 7. 输出

| 名称 | 说明 |
|---|---|
| `remediation_strategy` | 请求的方式；两种方式均被阻断。 |

## 8. 示例

本目录提供两种模式及条件接管预览。

## 9. 说明

使用运行环境凭据。复用原 State，停用时默认保留配置与绑定。现有用户、策略及其他绑定不得清理。

新建策略仅在确认归属、解除本栈绑定且无外部使用后才考虑删除。
