module "groups" {
    source = "./groups"
}

module "oidc-clients" {
    source = "./oidc-clients"
    base_domain = var.base_domain
}