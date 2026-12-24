provider "volcenginecc" {
  region = var.region
  endpoints = var.cloud_control_endpoint == null ? null : {
    cloudcontrolapi = var.cloud_control_endpoint
  }
}
