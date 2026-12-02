locals {
  gateway = "10.0.0.138"

  k3s_nodes = {
    dojo = { vm_id = 141, ip = "10.0.0.41", datastore = "local-zfs", memory = 16384, gvt = null }
    tojo = { vm_id = 241, ip = "10.0.0.42", datastore = "tojo-data", memory = 16384, gvt = "i915-GVTg_V5_4" }
    mojo = { vm_id = 341, ip = "10.0.0.43", datastore = "local-zfs", memory = 16384, gvt = null }
  }

  k3s_hosts = { for k, v in local.k3s_nodes : "k3s-${k}" => v.ip }
  gpu_hosts = [for k, v in local.k3s_nodes : "k3s-${k}" if v.gvt != null]
}

resource "proxmox_virtual_environment_vm" "k3s" {
  for_each = local.k3s_nodes

  name        = "k3s-${each.key}"
  node_name   = each.key
  vm_id       = each.value.vm_id
  pool_id     = "k3s"
  description = "k3s node, managed by OpenTofu"

  reboot_after_update = false

  # Purging also removes the VM from the vzdump exclusion list.
  purge_on_destroy = false

  cpu {
    cores = 4
    type  = "host"
  }

  memory {
    dedicated = each.value.memory
    floating  = each.value.memory
  }

  disk {
    datastore_id = each.value.datastore
    import_from  = "local:import/debian-13-genericcloud-amd64.qcow2"
    interface    = "scsi0"
    size         = 60
  }

  disk {
    datastore_id = each.value.datastore
    interface    = "scsi1"
    size         = 120
    file_format  = "raw"
    discard      = "on"
    backup       = false
    replicate    = false
  }

  network_device {
    bridge = "vmbr0"
  }

  dynamic "hostpci" {
    for_each = each.value.gvt == null ? [] : [each.value.gvt]
    content {
      device  = "hostpci0"
      mapping = "igpu"
      mdev    = hostpci.value
      pcie    = false
    }
  }

  initialization {
    datastore_id = each.value.datastore

    ip_config {
      ipv4 {
        address = "${each.value.ip}/24"
        gateway = local.gateway
      }
    }

    dns {
      servers = [local.gateway]
    }

    user_account {
      username = "debian"
      keys     = [trimspace(file(pathexpand(var.ssh_public_key_file)))]
    }
  }

  agent {
    enabled = true
  }

  operating_system {
    type = "l26"
  }

  serial_device {}
}
