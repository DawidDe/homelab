terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}

provider "aws" {
	region = "us-east-1"
	access_key = var.s3_access_key
	secret_key = var.s3_secret_key

	s3_use_path_style = true

	skip_credentials_validation = true
	skip_metadata_api_check     = true
	skip_region_validation      = true
	skip_requesting_account_id  = true

	endpoints {
		s3 = "https://s3.${var.base_domain}"
	}
}