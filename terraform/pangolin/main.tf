module "sites" {
  source = "./sites"
}

module "resources" {
  source = "./resources"
  heimdall_site_id = module.sites.heimdall_site_id
  thor_site_id = module.sites.thor_site_id
}