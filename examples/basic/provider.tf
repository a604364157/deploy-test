locals {
  iam_endpoint = var.iam_endpoint != null ? var.iam_endpoint : (var.region == "cn-guilin-boe" ? "volcengineapi-boe-stable.byted.org" : null)
}

provider "volcengine" {
  region             = var.region
  customer_endpoints = local.iam_endpoint == null ? null : "iam:${local.iam_endpoint}"
}
