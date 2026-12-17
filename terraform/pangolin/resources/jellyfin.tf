resource "pangolin_resource" "jellyfin" {
    name = "Jellyfin"
    subdomain = "jellyfin"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "jellyfin" {
    resource_id = pangolin_resource.jellyfin.id
    site_id = var.thor_site_id

    method = "http"
    ip = "jellyfin.jellyfin.svc.cluster.local"
    port = 8096

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "jellyfin.jellyfin.svc.cluster.local"
    hc_port = 8096
    hc_path = "/health"
    hc_status = 200
    hc_timeout = 5
}