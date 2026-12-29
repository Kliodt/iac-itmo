data "yandex_compute_image" "ubuntu" {
  family = var.image_family
}

resource "yandex_vpc_network" "cluster" {
  name = "iac-cluster"
}

resource "yandex_vpc_subnet" "node" {
  for_each = var.nodes

  name           = "iac-${each.key}"
  network_id     = yandex_vpc_network.cluster.id
  zone           = each.value.zone
  v4_cidr_blocks = [each.value.cidr]
}

resource "yandex_vpc_security_group" "cluster" {
  name       = "iac-cluster"
  network_id = yandex_vpc_network.cluster.id

  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["${var.operator_ip}/32"]
  }

  ingress {
    protocol       = "TCP"
    port           = 30080
    v4_cidr_blocks = ["${var.operator_ip}/32"]
  }

  ingress {
    protocol       = "ANY"
    v4_cidr_blocks = [for node in var.nodes : node.cidr]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

locals {
  key_path = pathexpand(var.ssh_key_path)

  cloud_config = {
    users = [{
      name                = var.ssh_user
      shell               = "/bin/bash"
      sudo                = "ALL=(ALL) NOPASSWD:ALL"
      ssh_authorized_keys = [file("${local.key_path}.pub")]
    }]
  }
}

resource "yandex_compute_instance" "node" {
  for_each = var.nodes

  name        = each.key
  hostname    = each.key
  zone        = each.value.zone
  platform_id = var.platform_id

  allow_stopping_for_update = true

  resources {
    cores         = each.value.cores
    core_fraction = each.value.core_fraction
    memory        = each.value.memory
  }

  scheduling_policy {
    preemptible = false
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = each.value.disk_size
      type     = each.value.disk_type
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.node[each.key].id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.cluster.id]
  }

  metadata = {
    user-data = "#cloud-config\n${yamlencode(local.cloud_config)}"
  }
}
