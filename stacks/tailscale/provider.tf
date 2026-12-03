# Configures the Tailscale provider: how to log in to the Tailscale API.
# The values come from variables.tf and are filled in by terraform.tfvars
# (or TF_VAR_* environment variables). Nothing is hard-coded here.
provider "tailscale" {
  tailnet             = var.tailnet          # your Tailscale network name
  oauth_client_id     = var.ts_client_id     # OAuth "username" for the API
  oauth_client_secret = var.ts_client_secret # OAuth "password" (keep secret!)
}
