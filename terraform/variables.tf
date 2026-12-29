variable "operator_ip" {
  description = "Operator's public IPv4 address"
  type        = string
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"
}

variable "ssh_key_path" {
  description = "SSH key path"
  type        = string
  default     = "~/.ssh/id_ed25519"
}

variable "image_family" {
  type    = string
  default = "ubuntu-2404-lts"
}

variable "platform_id" {
  type    = string
  default = "standard-v3"
}

variable "nodes" {
  type = map(object({
    zone          = string
    cidr          = string
    memory        = number
    cores         = optional(number, 2)
    core_fraction = optional(number, 50)
    disk_size     = optional(number, 20)
    disk_type     = optional(string, "network-hdd")
  }))

  default = {
    control-plane = {
      zone   = "ru-central1-d"
      cidr   = "192.168.10.0/24"
      memory = 6
    }
    worker = {
      zone   = "ru-central1-a"
      cidr   = "192.168.20.0/24"
      memory = 4
    }
  }
}
