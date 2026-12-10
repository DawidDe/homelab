resource "pocketid_client" "openbao" {
  name          = "Openbao"
  launch_url    = "https://openbao.${var.base_domain}/"
  dark_logo_url = "https://cdn.jsdelivr.net/gh/selfhst/icons/svg/openbao.svg"

  callback_urls = []

  allowed_user_groups = [
    "pocketid_group.admin.id"
  ]
}