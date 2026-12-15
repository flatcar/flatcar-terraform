output "private_ip" {
  value = {
    for key in var.machines :
    "${var.cluster_name}-${key}" => outscale_vm.machine[key].private_ip
  }
}

output "public_ip" {
  value = {
    for key, ip in outscale_public_ip.machine :
    "${var.cluster_name}-${key}" => ip.public_ip
  }
}

output "vm_id" {
  value = {
    for key in var.machines :
    "${var.cluster_name}-${key}" => outscale_vm.machine[key].vm_id
  }
}

output "ssh_private_key" {
  value = var.create_keypair ? local_sensitive_file.private_key[0].filename : null
}
