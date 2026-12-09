# personal-infra

- `stacks/tailscale`: tailnet policy (OpenTofu)
- `playbooks/`, `roles/`: ufw and sshd on `protogen` and `spark`, CrowdSec on `protogen` (Ansible)

Tools come from the dev shell: `nix develop`. Flakes only see git-tracked files, so stage `flake.nix`/`flake.lock` first.

## Tailscale

`acl.tf` is the whole tailnet policy. Anything not in it (SSH rules, tags, etc.) is deleted on apply.

Credentials: an OAuth client with policy-file write and devices:core write (devices read is not enough for `device_keys.tf`). Set `TF_VAR_ts_client_id` / `TF_VAR_ts_client_secret`, or copy `terraform.tfvars.example` to `terraform.tfvars` (git-ignored).

First run: the provider refuses to overwrite a policy it didn't create, so import the live one:

```sh
cd stacks/tailscale
tofu init
tofu import tailscale_acl.this acl
tofu plan    # diff against the live policy
tofu apply
```

Devices, inbound-only hosts and hosts with key expiry disabled (`no_key_expiry_hosts`) are in `variables.tf`. New devices aren't reachable until added there.

State is local and git-ignored. Back it up; don't commit it.

## Hosts

`playbooks/security.yml` applies `ufw` and `sshd` to group `servers`, and `crowdsec` to group `crowdsec` (`inventory/hosts.yml`).

```sh
ansible-playbook --check --diff -l protogen playbooks/security.yml   # dry run
ansible-playbook -l protogen playbooks/security.yml
ansible-playbook -l spark --ask-become-pass playbooks/security.yml
```

The hosts' login shell is nushell, so `ansible_shell_executable: /bin/bash` stays.

### ufw

`ufw_rules` in `inventory/host_vars/<host>.yml` is the host's complete rule set. Rules not listed are deleted. Write each rule as `sudo ufw show added` prints it, without `ufw ` and the comment. If a rule isn't in that notation, the run stops before deleting anything. Comments are set only when a rule is added.

`cloudflare_ips` (protogen) feeds both the port-80 rules and the CrowdSec allowlist. It's copied from cloudflare.com/ips, so update it when Cloudflare's ranges change.

### sshd

Key-only login, no root login, and only `sshd_allow_users` may log in (`group_vars/all.yml`, overridden per host). Keys aren't managed here: add a key to `~/.ssh/authorized_keys` on the host before relying on it. The run refuses to continue if the account it logs in with isn't allowed, and it tests the config before reloading sshd, so open sessions stay up.

### CrowdSec

Engine plus nftables firewall bouncer. `trusted_networks` (`inventory/group_vars/all.yml`) is never banned.

Per-host settings (`inventory/host_vars/<host>.yml`):

- `crowdsec_extra_collections`, `crowdsec_extra_acquisitions`: extra log sources
- `crowdsec_allowlists`: IPs never banned, including by the community blocklist

Ansible overwrites what it manages in `/etc/crowdsec`; don't hand-edit it. Needs CrowdSec ≥ 1.6.8 (allowlists). Older distro packages fail the version check, so add CrowdSec's apt repo.

Check a host:

```sh
ssh protogen 'bash -s' <<'EOF'
sudo cscli decisions list
sudo cscli bouncers list
sudo cscli metrics show acquisition
EOF
```

Docker-published ports bypass both ufw and the bouncer.
