variable "machines" {
  type        = list(string)
  description = "Machine names, corresponding to server-configs/NAME.yaml files"
  default     = ["server1"]
}

variable "cluster_name" {
  type        = string
  description = "Cluster name used as prefix for the machine names"
  default     = "flatcar-terraform"
}

variable "keypair_name" {
  type        = string
  description = "Name of the Outscale keypair of the machines. Defaults to cluster_name."
  default     = null
}

variable "create_keypair" {
  type        = bool
  description = "Create the keypair. Set to false to use an existing keypair named keypair_name."
  default     = true
}

variable "ssh_keys" {
  type        = list(string)
  default     = []
  description = "Additional SSH public keys for user 'core'."
}

variable "region" {
  type        = string
  description = "Outscale region"
  default     = "eu-west-2"
}

variable "profile" {
  type        = string
  description = "Profile of the Outscale config file (~/.osc/config.json). Leave empty to use OSC_ACCESS_KEY / OSC_SECRET_KEY."
  default     = null
}

variable "image_id" {
  type        = string
  description = "ID of the Flatcar OMI to boot (see README to import one)"
}

variable "vm_type" {
  type        = string
  description = "Outscale VM type"
  default     = "tinav6.c1r1p2"
}

variable "root_volume_size" {
  type        = number
  description = "Size of the root volume, in GiB. Leave empty to use the size of the image, the smallest allowed."
  default     = null
}

variable "root_volume_type" {
  type        = string
  description = "Type of the root volume (standard, gp2 or io1)"
  default     = "standard"
}

variable "subnet_id" {
  type        = string
  description = "ID of an existing subnet to deploy into. Leave empty to create a new Net with a public subnet."
  default     = null
}

variable "public_ip" {
  type        = bool
  description = "Attach a public IP to each machine. The subnet must route to an internet service."
  default     = true
}

variable "ssh_cidrs" {
  type        = list(string)
  description = "IP ranges allowed to connect with SSH (22/tcp)"
  default     = ["0.0.0.0/0"]
}

variable "server_configs_dir" {
  type        = string
  description = "Directory holding the NAME.yaml Butane configs. Defaults to server-configs/ in this example."
  default     = null
}
