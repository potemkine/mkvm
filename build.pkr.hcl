packer {
  required_plugins {
    virtualbox = {
      version = ">= 1.0.0"
      source = "github.com/hashicorp/virtualbox"
    }
    ansible = {
      version = ">= 1.0.0"
      source = "github.com/hashicorp/ansible"
    }
  }
}

# --------------------------------------------------------------------------- #
# Variables
# --------------------------------------------------------------------------- #

variable "vm_name" {
  type = string
  default = "my-ubuntu-vm"
}

variable "cpus" {
  type = number
  default = 2
}

variable "memory" {
  type = number
  default = 4096
}

variable "disk_size" {
  type = number
  default = 20960 # 20 GB
}

variable "iso_url" {
  type = string
  default = "https://releases.ubuntu.com/resolute/ubuntu-26.04-live-server-amd64.iso"
}

variable "iso_checksum" {
  type = string
  default = "sha256:dec49008a71f6098d0bcfc822021f4d042d5f2db279e4d75bdd981304f1ca5d9"
}

variable "ssh_username" {
  type = string
  default = "stag"
}


variable "ssh_password" {
  type = string
  default = "stag"
  sensitive = true
}

# --------------------------------------------------------------------------- #
# Source
# --------------------------------------------------------------------------- #

source "virtualbox-iso" "ubuntu" {
  vm_name = var.vm_name
  cpus = var.cpus
  memory = var.memory
  disk_size = var.disk_size
  guest_os_type = "Ubuntu_64"

  # ISO
  iso_url = var.iso_url
  iso_checksum = var.iso_checksum

  # Boot & autoinstall
  boot_wait = "2s"
  boot_command = [
    #"e<wait2>",
    #"<down><down><down><end>",
    #"autoinstall ds='nocloud-net;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/",
    #"<f10>"
    "<wait2>",
    "c<wait3>",
    "linux /casper/vmlinuz autoinstall ds='nocloud-net;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/'<enter><wait3>",
    "initrd /casper/initrd<enter><wait3>",
    "boot<enter>"
  ]

  # Serve the autoinstall config via HTTP
  http_directory = "http"

  # SSH connection (used by provisioners)
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout = "30m"

  # Shutdown
  shutdown_command = "echo '${var.ssh_password}' | sudo -S shutdown -P now"

  # Output
  output_directory = "output-${var.vm_name}"
  format = "ova"

  vboxmanage = [
    ["modifyvm", "{{.Name}}", "--nat-localhostreachable1", "on"],
    ["modifyvm", "{{.Name}}", "--graphicscontroller", "vmsvga"],
    ["modifyvm", "{{.Name}}", "--vram", "128"],
    ["modifyvm", "{{.Name}}", "--audio", "none"],
    ["modifyvm", "{{.Name}}", "--natpf1", "ssh,tcp,,45000,,22"]
  ]
}

# --------------------------------------------------------------------------- #
# Build
# --------------------------------------------------------------------------- #

build {
  name = "ubuntu-base"
  sources = ["source.virtualbox-iso.ubuntu"]

  # Wait for cloud-init / autoinstall to fully complete
  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 5; done"
    ]
  }

  # Run the Ansible playbook
#  provisioner "ansible" {
#    playbook_file = "ansible/playbook.yaml"
#    user = var.ssh_username
#    use_proxy = false
#    extra_arguments = [
#      "--extra-vars", "ansible_sudo_pass=${var.ssh_password}",
#      "--extra-vars", "ansible_ssh_pass=${var.ssh_password}"
#    ]
#  }

  post-processor "manifest" {
    output = "manifest.json"
    strip_path = true
  }
}
