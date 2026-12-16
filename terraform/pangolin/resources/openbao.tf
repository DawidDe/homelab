resource "pangolin_resource" "openbao" {
    name = "Openbao"
    subdomain = "openbao"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "openbao" {
    resource_id = pangolin_resource.openbao.id
    site_id = var.heimdall_site_id

    method = "http"
    ip = "openbao"
    port = 8200

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "openbao"
    hc_port = 8200
    hc_path = "/v1/sys/health"
    hc_status = 200
    hc_timeout = 5
}