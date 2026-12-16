provider "incus" {
    generate_client_certificates = true
    accept_remote_certificate = true
    default_remote = "thor"

    remote {
        name = "thor"
        address = "https://192.168.178.3:8443"
        token = ""
    }
}

provider "pocketid" {
    base_url  = "https://pocket-id.${var.base_domain}"
    api_token = var.pocket_id_api_token
}

provider "pangolin" {
    url = "https://pangolin${var.base_domain}/"
    org_id = "homelab"
}

module "pangolin" {
    source = "./pocket-id"
}