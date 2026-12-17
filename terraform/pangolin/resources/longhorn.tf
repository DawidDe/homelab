resource "pangolin_site_resource" "longhorn" {
    name = "Longhorn"
    subdomain = "longhorn"
    domain_id = "domain1"

    mode = "http"

    site_id = var.thor_site_id
    scheme = "http"
    destination = "longhorn-frontend.longhorn-system.svc.cluster.local"
    destination_port = 80
}