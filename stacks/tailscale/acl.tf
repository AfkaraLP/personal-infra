# WARNING: this replaces the ENTIRE tailnet policy (all access rules).
# Before applying, export the current policy from the admin console (Access
# controls) and check `tofu plan` output so you know what will change.

# "data" reads existing things instead of creating them. Here it looks up each
# inbound-only host in Tailscale to get its current IP addresses.
data "tailscale_device" "inbound_only" {
  for_each = toset(var.inbound_only_hosts) # one lookup per host in the list
  name     = "${each.value}.${var.tailnet}"
}

# Every device in the tailnet, used to find the IPv6 address that belongs to
# each IPv4 address in var.devices.
data "tailscale_devices" "all" {}

# "locals" are intermediate values, like variables inside this file only.
locals {
  # name => all Tailscale addresses (IPv4 and IPv6) of that device. A device is
  # matched by its IPv4; one that isn't found (e.g. shared in from another
  # tailnet) keeps just the IPv4 from var.devices.
  device_addresses = {
    for name, ip in var.devices : name => distinct(concat([ip], flatten([
      for d in data.tailscale_devices.all.devices : d.addresses if contains(d.addresses, ip)
    ])))
  }

  # Destinations for the normal rule: every device except the inbound-only ones.
  # "ip:*" means "any port on that IP".
  reachable_ips = flatten([
    for name, addrs in local.device_addresses : [for ip in addrs : "${ip}:*"]
    if !contains(var.inbound_only_hosts, name)
  ])

  # Destinations for the open rule: the IPs of the inbound-only hosts.
  inbound_only_ips = flatten([
    for d in data.tailscale_device.inbound_only : [for ip in d.addresses : "${ip}:*"]
  ])

  # Devices allowed to START connections (all in the device list).
  trusted_ips = flatten(values(local.device_addresses))

  # The final policy document, in the JSON shape Tailscale expects.
  policy = {
    acls = [
      # Rule 1: any member of the tailnet can reach the inbound-only hosts.
      {
        action = "accept"
        src    = ["autogroup:member"]
        dst    = local.inbound_only_ips
      },
      # Rule 2: trusted devices can reach the other devices.
      {
        action = "accept"
        src    = local.trusted_ips
        dst    = local.reachable_ips
      },
    ]
  }
}

# A "resource" is something Terraform manages. This one sets the Tailscale ACL
# (access-control list) to the policy built above, written as JSON.
resource "tailscale_acl" "this" {
  acl = jsonencode(local.policy)
}
