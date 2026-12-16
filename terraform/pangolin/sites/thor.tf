resource "pangolin_site" "thor" {
    name = "Thor"
    
    depends_on = [ pangolin_site.heimdall ]
}