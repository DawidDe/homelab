resource "pangolin_resource" "omni" {
    name = "Omni"
    subdomain = "omni"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "omni" {
    resource_id = pangolin_resource.omni.id
    site_id = var.heimdall_site_id

    method = "http"
    ip = "omni"
    port = 8080

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "omni"
    hc_port = 8080
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}

resource "pangolin_resource" "omni-api" {
    name = "Omni API"
    subdomain = "api.omni"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "omni-api" {
    resource_id = pangolin_resource.omni-api.id
    site_id = var.heimdall_site_id

    method = "http"
    ip = "omni"
    port = 8090

    hc_enabled = false
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "omni"
    hc_port = 8090
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}

resource "pangolin_resource" "omni-kube" {
    name = "Omni Kube API"
    subdomain = "kube.omni"
    domain_id = "domain1"

    mode = "http"

    sso = false
}

resource "pangolin_target" "omni-kube" {
    resource_id = pangolin_resource.omni-kube.id
    site_id = var.heimdall_site_id

    method = "http"
    ip = "omni"
    port = 8100

    hc_enabled = true
    hc_mode = "http"
    hc_method = "GET"
    hc_scheme = "http"
    hc_hostname = "omni"
    hc_port = 8100
    hc_path = "/"
    hc_status = 200
    hc_timeout = 5
}