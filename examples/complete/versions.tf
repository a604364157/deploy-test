terraform {
  required_version = ">= 1.5.7"

  required_providers {
    volcengine = {
      source  = "volcengine/volcengine"
      version = "= 0.0.196"
    }
  }
}
