# Variables are the inputs to this config. Set them in terraform.tfvars (or as
# environment variables). "default" is used if you don't set a value.

# Your Tailscale network name (shown in the Tailscale admin console).
variable "tailnet" {
  type    = string
  default = "cheetoh-degree.ts.net"
}

# OAuth client ID and secret so this code may log in to the Tailscale API.
variable "ts_client_id" {
  type = string
}

# "sensitive = true" hides the value in terminal output.
variable "ts_client_secret" {
  type      = string
  sensitive = true
}

# Hosts that others can connect TO, but which can't start connections OUT.
variable "inbound_only_hosts" {
  description = "Devices that can receive connections from the tailnet but cannot start connections to other devices."
  type        = list(string)
  default     = ["hp-doerthe"]
}

# A map of "device name => Tailscale IP address" for every device in the network.
# Tailscale gives each device an IP starting with 100.x.x.x.
variable "devices" {
  description = "Tailnet device IPs (hostname => IPv4) that remain reachable."
  type        = map(string)
  default = {
    "nixos"                           = "100.92.9.49"
    "butterbot"                       = "100.101.39.85"
    "debian"                          = "100.126.210.124"
    "desktop-j4hvcjv"                 = "100.107.241.94"
    "macair"                          = "100.113.36.111"
    "nickac-pc.werewolf-scala.ts.net" = "100.113.151.104"
    "protogen"                        = "100.74.149.44"
    "spark"                           = "100.82.187.90"
    "yes"                             = "100.107.246.97"
  }
}

# Hosts whose node key should never expire (see device_keys.tf).
variable "no_key_expiry_hosts" {
  description = "Devices with Tailscale key expiry disabled."
  type        = list(string)
  default     = ["nixos", "protogen", "spark"]
}
