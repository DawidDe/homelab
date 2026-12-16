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
    pangolin = {
      source  = "stackopshq/pangolin"
      version = "1.7.1"
    }
  }
}