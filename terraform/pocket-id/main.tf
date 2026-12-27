module "groups" {
    source = "./groups"
}

module "oidc-clients" {
    source = "./oidc-clients"
    base_domain = var.base_domain
    admins_group_id = module.groups.admins_group_id
    users_group_id = module.groups.users_group_id
}