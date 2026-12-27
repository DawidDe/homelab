resource "pocketid_group" "users" {
    name          = "users"
    friendly_name = "Users"
}

output "users_group_id" {
  value = pocketid_group.users.id
}