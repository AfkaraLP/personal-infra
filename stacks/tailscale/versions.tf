# This file pins which tool version and which provider plugin version to use.
# Pinning keeps results repeatable: the same code gives the same result later.
terraform {
  # Minimum version of OpenTofu/Terraform required to run this code.
  required_version = ">= 1.6"

  required_providers {
    # A "provider" is a plugin that talks to an outside service. This one talks
    # to the Tailscale API. "~> 0.30" means >= 0.30 and < 1.0.
    tailscale = {
      source  = "tailscale/tailscale" # where to download the plugin from
      version = "~> 0.30"             # allows 0.30.x and later 0.x; the lock file pins the exact build
    }
  }
}
