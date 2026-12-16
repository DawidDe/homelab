resource "pangolin_resource" "immich" {
    name = "Immich"
    subdomain = "immich"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "immich" {
    resource_id = pangolin_resource.immich.id
    site_id = var.thor_site_id

    method = "http"
    ip = "immich-server.immich.svc.cluster.local"
    port = 2283

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "immich-server.immich.svc.cluster.local"
    hc_port = 2283
    hc_path = "/api/server/ping"
    hc_status = 200
    hc_timeout = 5
}