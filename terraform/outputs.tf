locals {
  hosts = {
    for name, vm in yandex_compute_instance.node : name => {
      ansible_host = vm.network_interface[0].nat_ip_address
      private_ip   = vm.network_interface[0].ip_address
    }
  }
}

resource "local_file" "inventory" {
  filename = "${path.module}/../ansible/inventory.yml"
  content = yamlencode({
    all = {
      vars = {
        ansible_user                 = var.ssh_user
        ansible_ssh_private_key_file = local.key_path
      }
      children = {
        control_plane = { hosts = { "control-plane" = local.hosts["control-plane"] } }
        workers       = { hosts = { worker = local.hosts["worker"] } }
      }
    }
  })
  file_permission = "0644"
}

output "nodes" {
  value = {
    for name, host in local.hosts : name => {
      public_ip  = host.ansible_host
      private_ip = host.private_ip
      ssh        = "ssh -i '${local.key_path}' ${var.ssh_user}@${host.ansible_host}"
    }
  }
}

output "app_url" {
  value = "http://${local.hosts["worker"].ansible_host}:30080"
}
