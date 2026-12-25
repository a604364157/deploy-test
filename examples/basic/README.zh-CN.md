# BASIC 子用户权限策略绑定 示例

## 1. 概述

此示例显式选择绑定已有策略，依赖已核验的 IAM 用户和已有 System 或 Custom 策略。与 complete 相比，它只覆盖已有策略入口。

## 2. 用法

在本目录填入已核对的审计标识及用户名、Provider 地域和选中方式的参数。将运行凭据及持久 State 配置在调用方。当前可执行到 Plan，预期为 `provider-blocked`。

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
| `module.remediation` | 已有策略模式 |

## 6. 输入

| 名称 | 说明 |
|---|---|
| `region` | 调用方配置的地域。 |
| `target_resource_id` | 原审计标识。 |
| `target_user_name` | 同账号下已核验的 IAM UserName。 |
| `existing_policy_name` | 客户选定的已有策略名。 |
| `existing_policy_type` | `System` 或 `Custom`。 |

## 7. 输出

| 名称 | 说明 |
|---|---|
| `remediation_strategy` | 请求的方式；两种方式均被阻断。 |

## 8. 示例

本目录是最小已有策略入口。

## 9. 说明

使用运行环境凭据。复用原 State，停用时默认保留配置与绑定。现有用户、策略及其他绑定不得清理。
