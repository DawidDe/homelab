terraform {
  required_version = ">= 1.9.0"

  required_providers {
    pangolin = {
      source  = "stackopshq/pangolin"
      version = "1.7.1"
    }
  }
}

provider "pangolin" {
    url = "https://api.pangolin.${var.base_domain}/v1"
    api_key = var.pangolin_api_key
    org_id = "homelab"
}