# Lab security sweep (read-only compromise check)

Use when Luke asks whether an attacker reached a host or the lab. Everything here is read-only. Report findings and hardening ideas; change nothing without approval.

## Run order

1. Workstation first (logins, sockets, persistence, `pacman -Qkk`). Root-only facts need Luke's sudo window; ask for it once rather than guessing.
2. Primary PVE node: `ssh -T root@<pve-ip> 'bash -s' < scripts/security-sweep.sh`.
3. Other nodes from the primary (cluster SSH trust), LXCs with `pct exec <ctid> -- bash -s`, and agent VMs directly. The NAS by its Pass-agent SSH alias.
4. Home Assistant OS has no SSH unless the add-on is enabled (see `infrastructure-hygiene`). Say it was not swept, or ask Luke to enable the add-on temporarily.
5. The UniFi gateway's WAN port forwards are the real external attack surface. Reading them needs a UniFi API key or the console login (`infrastructure-hygiene` → port forwarding). Ask if neither is available.

## Extra checks per platform

- **PVE**: `pveum user list`, `pveum acl list` (unexpected realms, users, tokens); `pvecm status`; GUI logins are `POST /api2/extjs/access/ticket` in `/var/log/pveproxy/access.log*` (not `/api2/json`). Root's `authorized_keys` is a symlink to `/etc/pve/priv/authorized_keys`, shared cluster-wide.
- **PBS**: `proxmox-backup-manager user list` and `acl list`; `/var/log/proxmox-backup/api/auth.log*`. Huge `root@pam` success counts usually come from PVE's PBS storage polling.
- **TrueNAS**: `midclt call user.query` (roles, sudo, SSH keys, API key ids), `midclt call api_key.query`, and login history with `midclt call audit.query` filtered to `event=AUTHENTICATION`. Map a docker-network source address to its app with `docker inspect`.

## Known benign results

- `dpkg --verify` flags `proxmoxlib.js` and `pve-yew-mobile-gui/index.html.tpl` after the subscription-nag removal, and `/lib/modules/*/modules.*` and DKMS sources after module rebuilds.
- LXCs show `container-getty@.service` modified and a root `tty1` login that never ends (console autologin).
- A single "HIDDEN?" PID named `runc` or another short-lived process is a race between `ps` and `/proc`. Re-run before calling it a rootkit.
- SUID files under container overlay stores are image contents.
- On TrueNAS, HexOS runs as the `ix-hexos` app and its cloud link is the middleware vendor service (`wsocat` to the HexOS API as `www-data`). It holds an admin API key: a remote-admin path, not an intrusion.
- Failed SSH attempts for guessed usernames from tailnet or LAN agent hosts are agents trying the wrong user. Confirm the source is a known device (`tailscale whois <ip>`).

## Report

For each host: verdict, who logged in (key fingerprint + source mapped to a device), anything unexplained, then hardening items separately (password SSH enabled, keys shared across agent hosts, publicly exposed services). State what was not checked.
