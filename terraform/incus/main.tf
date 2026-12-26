module "vms" {
    source = "./vms"
    talos_controlplane = var.talos_controlplane
  talos_worker       = var.talos_worker
  home_assistant     = var.home_assistant
}