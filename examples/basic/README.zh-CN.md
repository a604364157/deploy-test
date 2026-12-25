# BASIC 子用户权限策略绑定 示例

## 1. 概述

此示例显式选择绑定已有策略，依赖已核验的 IAM 用户和已有 System 或 Custom 策略。与 complete 相比，它只覆盖已有策略入口。

## 2. 用法

可单独复制本目录；初始化只需安装指定 Provider。旧栈沿用原 State 和参数，升级 Plan 应只移动绑定地址，不应重建绑定。

在本目录填入已核对的审计标识、用户名、地域和已有策略的名称与类型。将运行凭据及持久 State 配置在调用方。Apply 前先核对 Plan 中只有本次绑定。

在已授权的环境执行。Apply 后第二次正常 Plan 应无变化；只有明确要清理本栈对象时才执行 Destroy。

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
| volcengine/volcengine | `= 0.0.196` |

## 4. Providers

| 名称 | 来源 |
|---|---|
| volcengine | `volcengine/volcengine` |

## 5. 资源

| 名称 | 说明 |
|---|---|
| `volcengine_iam_user_policy_attachment.target` | 将已有策略直接绑定到原用户 |

## 6. 输入

| 名称 | 说明 |
|---|---|
| `region` | Provider 地域，默认 `cn-guilin-boe`。 |
| `iam_endpoint` | IAM 服务主机名，不含 `https://`。`cn-guilin-boe` 默认走 `volcengineapi-boe-stable.byted.org`；其他地域未显式指定时由 Provider 选址。 |
| `target_resource_id` | 原审计标识。 |
| `target_user_name` | 同账号下已核验的 IAM UserName。 |
| `existing_policy_name` | 客户选定的已有策略名。 |
| `existing_policy_type` | `System` 或 `Custom`。 |

## 7. 输出

| 名称 | 说明 |
|---|---|
| `remediation_strategy` | 选定的修正方式。 |
| `attachment_result` | 直接绑定身份及 Provider ID。 |

## 8. 示例

本目录是最小已有策略入口。

## 9. 说明

使用运行环境凭据。复用原 State，停用时默认保留配置与绑定。现有用户、策略及其他绑定不得清理。
