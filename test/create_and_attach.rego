package rules

default compliant := false

default annotation := "The IAM user is directly attached to at least one permission policy."

compliant if {
	relationships := object.get(input.ConfigurationItem, "Relationships", [])
	is_array(relationships)
	some relationship in relationships
	relationship.ResourceType == "Volcengine::IAM::Policy"
}

annotation := "The IAM user has no directly attached permission policy." if {
	not compliant
}

default deploy := []

# 仅用于测试账号：用固定命名的测试策略验证新建和直接绑定，不读取 input.Args。
deploy := [{
	"executor": "infra_manager",
	"template": {
		"engine_version": "terraform-1.5.7",
		"source": {
			"connection_trn": "trn:inframanager::2147583238:connection/c632a54e-ae4b-4804-81d6-69fdf4dc880a",
			"repository_full_name": "a604364157/deploy-test",
			"branch": "main",
			"config_file_path": "/examples/complete",
		},
	},
	"variables": [
		{"key": "target_resource_id", "value": resource_id},
		{"key": "target_user_name", "value": user_name},
		{"key": "region", "value": region},
		{"key": "iam_endpoint", "value": "volcengineapi-boe-stable.byted.org"},
		{"key": "cloud_control_endpoint", "value": "cloudcontrol.cn-guilin-boe.volcengineapi-test.com"},
		{"key": "remediation_strategy", "value": "create_and_attach"},
		{"key": "custom_policy_name", "value": policy_name},
		{"key": "custom_policy_document", "value": policy_document},
		{"key": "custom_policy_description", "value": "Config IAM direct attachment test policy"},
	],
}] if {
	not compliant
	item := input.ConfigurationItem
	item.ResourceType == "Volcengine::IAM::User"
	object.get(item, "IsDeleted", false) == false
	resource_id := target_id(item)

	# UserName 单独取自配置；数字 UserId 只可能是审计标识。
	user_name := item.Configuration.UserName
	is_string(user_name)
	regex.match(`^[A-Za-z0-9_.@-]{1,64}$`, user_name)
	region := provider_region(item)

	# 对同一对象生成稳定名称，重复事件不改变策略身份。
	suffix := substring(crypto.sha256(json.marshal([resource_id, user_name])), 0, 16)
	policy_name := sprintf("ConfigIamBindingTest-%s", [suffix])
	policy_document := json.marshal({"Statement": [{
		"Effect": "Deny",
		"Action": ["tos:List*"],
		"Resource": [sprintf("trn:tos:::config-iam-binding-test-%s", [suffix])],
	}]})
}

audit_id(value) := value if {
	is_string(value)
	value != ""
	trim_space(value) == value
} else := format_int(value, 10) if {
	is_number(value)
	value > 0
	floor(value) == value
}

target_id(item) := id if {
	id := audit_id(item.ResourceId)
} else := id if {
	id := audit_id(item.ResourceIdentifier)
}

provider_region(item) := region if {
	region := item.Region
	is_string(region)
	regex.match(`^[a-z]{2}-[a-z0-9]+(-[a-z0-9]+)*$`, region)
} else := "cn-guilin-boe"
