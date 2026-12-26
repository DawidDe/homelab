terraform {
  required_version = ">= 1.9.0"

  required_providers {
    pocketid = {
      source  = "pocket-id/pocketid"
      version = "3.2.0"
    }
  }
}

provider "pocketid" {
    base_url  = "https://pocket-id.${var.base_domain}"
    api_token = var.pocket_id_api_token
}