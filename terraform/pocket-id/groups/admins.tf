resource "pocketid_group" "admins" {
    name          = "admins"
    friendly_name = "Admins"
}

output "admins_group_id" {
  value = pocketid_group.admins.id
}