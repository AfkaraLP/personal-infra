# Devices whose Tailscale node key never expires, so they stay on the tailnet
# without a periodic re-login.
data "tailscale_device" "no_key_expiry" {
  for_each = toset(var.no_key_expiry_hosts)
  name     = "${each.value}.${var.tailnet}"
}

resource "tailscale_device_key" "no_key_expiry" {
  for_each            = data.tailscale_device.no_key_expiry
  device_id           = each.value.node_id
  key_expiry_disabled = true
}
