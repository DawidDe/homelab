resource "pocketid_client" "omni" {
  name          = "Omni"
  launch_url    = "https://omni.${var.base_domain}/"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/sidero-omni.svg"

  callback_urls = [
    "https://omni.${var.base_domain}/oidc/consume",
  ]

  allowed_user_groups = [
    "pocketid_group.admin.id"
  ]
}