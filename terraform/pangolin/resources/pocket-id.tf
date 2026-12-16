data "pangolin_domains" "all" {}

resource "pangolin_resource" "pocket-id" {
    name = "Pocket-ID"
    subdomain = "pocket-id"
    domain_id = data.pangolin_domains.all.domains[0].domain_id

    mode = "http"
}

resource "pangolin_target" "pocket-id" {
    resource_id = pangolin_resource.pocket-id.id
    site_id = pangolin_site.thor.id

    method = "http"
    ip = "pocket-id"
    port = 1411

    hc_enabled = true
    hc_mode = "http"
    hc_method = "http"
    hc_scheme = "GET"
    hc_hostname = "pocket-id"
    hc_port = 1411
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}