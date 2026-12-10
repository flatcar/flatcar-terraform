terraform {
  # 1.11 brings write-only attributes, used for the VM keypair.
  required_version = ">= 1.11.0"
  required_providers {
    outscale = {
      source  = "outscale/outscale"
      version = "1.9.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.6.1"
    }
  }
}

# Credentials come from the environment (OSC_ACCESS_KEY / OSC_SECRET_KEY)
# or from a profile of the Outscale config file (~/.osc/config.json).
provider "outscale" {
  region  = var.region
  profile = var.profile
}
