resource "pocketid_client" "immich" {
  name          = "Immich"
  launch_url    = "https://immich.${var.base_domain}/"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/immich.svg"

  callback_urls = [
    "https://immich.${var.base_domain}/auth/login",
    "https://immich.${var.base_domain}/user-settings",
    "app.immich:///oauth-callback"
  ]

  allowed_user_groups = [
    "pocketid_group.admin.id",
    "pocketid_group.users.id"
  ]
}