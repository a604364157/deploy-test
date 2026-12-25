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

# 仅用于测试账号：绑定系统策略 TOSReadOnlyAccess，不读取 input.Args。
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
		{"key": "remediation_strategy", "value": "attach_existing"},
		{"key": "existing_policy_name", "value": "TOSReadOnlyAccess"},
		{"key": "existing_policy_type", "value": "System"},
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
