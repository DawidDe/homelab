terraform {
  required_providers {
    incus = {
      source = "lxc/incus"
      version = "1.2.1"
    }
  }
}

provider "incus" {
    generate_client_certificates = true
    accept_remote_certificate = true
    default_remote = "thor"

    remote {
        name = "thor"
        address = "https://192.168.178.3:8443"
        token = "${var.incus_api_key}"
    }
}