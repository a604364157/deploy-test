variable "region" {
  description = "Region used by the deployment root to configure the Volcengine Provider."
  type        = string
  nullable    = false
}

provider "volcengine" {
  region = var.region
}
