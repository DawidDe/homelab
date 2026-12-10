terraform {
  required_providers {
    incus = {
      source = "lxc/incus"
      version = "1.2.1"
    }
    pocketid = {
      source  = "pocket-id/pocketid"
      version = "~> 2.6"
    }
  }
}