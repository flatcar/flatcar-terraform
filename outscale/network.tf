# With no subnet_id, we create a Net with one public subnet. Otherwise we
# deploy into the given subnet and only create the security group.
locals {
  create_network = var.subnet_id == null
  subnet_id      = local.create_network ? outscale_subnet.flatcar[0].subnet_id : var.subnet_id
  net_id         = local.create_network ? outscale_net.flatcar[0].net_id : data.outscale_subnet.existing[0].net_id
}

data "outscale_subnet" "existing" {
  count = local.create_network ? 0 : 1
  filter {
    name   = "subnet_ids"
    values = [var.subnet_id]
  }
}

resource "outscale_net" "flatcar" {
  count    = local.create_network ? 1 : 0
  ip_range = "10.0.0.0/16"
  tags {
    key   = "Name"
    value = var.cluster_name
  }
}

resource "outscale_subnet" "flatcar" {
  count          = local.create_network ? 1 : 0
  net_id         = outscale_net.flatcar[0].net_id
  ip_range       = "10.0.1.0/24"
  subregion_name = "${var.region}a"
  tags {
    key   = "Name"
    value = var.cluster_name
  }
}

resource "outscale_internet_service" "flatcar" {
  count = local.create_network ? 1 : 0
  tags {
    key   = "Name"
    value = var.cluster_name
  }
}

resource "outscale_internet_service_link" "flatcar" {
  count               = local.create_network ? 1 : 0
  internet_service_id = outscale_internet_service.flatcar[0].internet_service_id
  net_id              = outscale_net.flatcar[0].net_id
}

resource "outscale_route_table" "flatcar" {
  count  = local.create_network ? 1 : 0
  net_id = outscale_net.flatcar[0].net_id
  tags {
    key   = "Name"
    value = var.cluster_name
  }
}

resource "outscale_route" "default" {
  count                = local.create_network ? 1 : 0
  route_table_id       = outscale_route_table.flatcar[0].route_table_id
  destination_ip_range = "0.0.0.0/0"
  gateway_id           = outscale_internet_service_link.flatcar[0].internet_service_id
}

resource "outscale_route_table_link" "flatcar" {
  count          = local.create_network ? 1 : 0
  route_table_id = outscale_route_table.flatcar[0].route_table_id
  subnet_id      = outscale_subnet.flatcar[0].subnet_id
}

resource "outscale_security_group" "flatcar" {
  security_group_name = "${var.cluster_name}-ssh"
  description         = "Allow SSH - Managed by Terraform"
  net_id              = local.net_id
  tags {
    key   = "Name"
    value = "${var.cluster_name}-ssh"
  }
}

resource "outscale_security_group_rule" "ssh" {
  flow              = "Inbound"
  security_group_id = outscale_security_group.flatcar.security_group_id
  rules {
    from_port_range = 22
    to_port_range   = 22
    ip_protocol     = "tcp"
    ip_ranges       = var.ssh_cidrs
  }
}
