data "pangolin_site" "thor" {
    nice_id = "thor"
}

resource "pangolin_resource" "pocket-id" {
    name = "Pocket ID"
    subdomain = "pocket-id"
    domain_id = "domain1"

    mode = "http"
}

resource "pangolin_target" "pocket-id" {
    resource_id = pangolin_resource.pocket-id.id
    site_id = data.pangolin_site.thor.id

    method = "http"
    ip = "pocket-id"
    port = 1411

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "pocket-id"
    hc_port = 1411
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}