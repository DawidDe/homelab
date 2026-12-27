resource "pocketid_client" "rustfs" {
  name          = "RustFS"
  launch_url    = "https://rustfs.${var.base_domain}/"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/rustfs.svg"

  callback_urls = [
    "https://rustfs.${var.base_domain}/rustfs/admin/v3/oidc/callback/default"
  ]

  allowed_user_groups = [
    "var.admins_group_id"
  ]
}