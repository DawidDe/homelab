resource "pangolin_resource" "nextcloud" {
    name = "Nextcloud"
    subdomain = "nextcloud"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "nextcloud" {
    resource_id = pangolin_resource.nextcloud.id
    site_id = var.thor_site_id

    method = "http"
    ip = "nextcloud.nextcloud.svc.cluster.local"
    port = 8080

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "nextcloud.nextcloud.svc.cluster.local"
    hc_port = 8080
    hc_path = "/status.php"
    hc_status = 200
    hc_timeout = 5
}