resource "pangolin_resource" "pocket-id" {
    name = "Pocket ID"
    subdomain = "pocket-id"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "pocket-id" {
    resource_id = pangolin_resource.pocket-id.id
    site_id = var.heimdall_site_id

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