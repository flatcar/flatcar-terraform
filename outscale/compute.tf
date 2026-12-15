# Afterburn sets the public key of the VM keypair for the 'core' user at boot.
# By default Outscale generates the keypair; set create_keypair = false to use
# an existing one.
locals {
  keypair_name = coalesce(var.keypair_name, var.cluster_name)
}

resource "outscale_keypair" "machine" {
  count        = var.create_keypair ? 1 : 0
  keypair_name = local.keypair_name
}

# The generated private key is saved locally for later SSH connections.
resource "local_sensitive_file" "private_key" {
  count                = var.create_keypair ? 1 : 0
  filename             = "${path.module}/.ssh/${local.keypair_name}.pem"
  content              = outscale_keypair.machine[0].private_key
  directory_permission = "0700"
  file_permission      = "0400"
}

# Recent Ignition reads Butane directly: no transpilation needed. Each
# machine config is a template that gets 'ssh_keys' and 'machine_name'.
locals {
  server_configs_dir = coalesce(var.server_configs_dir, "${path.module}/server-configs")
  user_data = {
    for m in var.machines : m => templatefile("${local.server_configs_dir}/${m}.yaml", {
      ssh_keys     = jsonencode(var.ssh_keys)
      machine_name = "${var.cluster_name}-${m}"
    })
  }
}

# The root volume cannot be smaller than the image: use its size by default.
data "outscale_image" "flatcar" {
  image_id = var.image_id
}

# Ignition and Afterburn only set the config and the SSH key on first boot:
# replace the VM when its config or its keypair changes.
resource "terraform_data" "first_boot" {
  for_each = toset(var.machines)
  input = {
    config  = sha256(local.user_data[each.key])
    keypair = local.keypair_name
  }
}

resource "outscale_vm" "machine" {
  for_each           = toset(var.machines)
  image_id           = var.image_id
  vm_type            = var.vm_type
  keypair_name_wo    = var.create_keypair ? outscale_keypair.machine[0].keypair_name : local.keypair_name # write-only: not kept in plan and state
  subnet_id          = local.subnet_id
  security_group_ids = [outscale_security_group.flatcar.security_group_id]
  user_data          = base64encode(local.user_data[each.key])

  block_device_mappings {
    device_name = "/dev/sda1"
    bsu {
      volume_size           = coalesce(var.root_volume_size, data.outscale_image.flatcar.block_device_mappings[0].bsu[0].volume_size)
      volume_type           = var.root_volume_type
      delete_on_vm_deletion = true
    }
  }

  tags {
    key   = "Name"
    value = "${var.cluster_name}-${each.key}"
  }

  lifecycle {
    replace_triggered_by = [terraform_data.first_boot[each.key]]
  }

  depends_on = [outscale_route.default, outscale_route_table_link.flatcar]
}

resource "outscale_public_ip" "machine" {
  for_each = var.public_ip ? toset(var.machines) : toset([])
  tags {
    key   = "Name"
    value = "${var.cluster_name}-${each.key}"
  }
}

resource "outscale_public_ip_link" "machine" {
  for_each  = outscale_public_ip.machine
  vm_id     = outscale_vm.machine[each.key].vm_id
  public_ip = each.value.public_ip
}
