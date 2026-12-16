module "sites" {
  source = "./sites"
}

module "resources" {
  source = "./resources"
  thor_site_id = module.sites.thor_site_id
}