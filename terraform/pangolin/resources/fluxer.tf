resource "pangolin_resource" "fluxer" {
    name = "Fluxer"
    subdomain = "fluxer"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "fluxer" {
    resource_id = pangolin_resource.fluxer.id
    site_id = var.thor_site_id

    method = "http"
    ip = "fluxer.fluxer.svc.cluster.local"
    port = 8080

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "fluxer.fluxer.svc.cluster.local"
    hc_port = 8080
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}