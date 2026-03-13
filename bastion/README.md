# SSH Bastion Host — Docker Container

Dockerized SSH jump host with fail2ban and rsyslog, designed for use with
OrbStack or Docker Desktop on macOS.

## Quick Start

```bash
# 1. Create data directories
mkdir -p ${DATA_PATH}/{host_keys,fail2ban}

# 2. Set up secrets
mkdir -p secrets
cp ~/.ssh/authorized_keys secrets/authorized_keys

# 3. Create .env
cp .env.example .env

# 4. Build and start
docker compose up -d --build

# 5. Test
ssh -p 22222 <your-user>@localhost
```

## What's Inside

| Service  | Purpose                                |
|----------|----------------------------------------|
| sshd     | Key-only SSH on port 22222             |
| fail2ban | Bans after 3 failures (1 hour)         |
| rsyslog  | Routes auth messages to /var/log/auth.log |

## Persistent Data

Stored at `${DATA_PATH}` (see `.env`), survives container rebuilds:

- **Host keys** → `host_keys/` (first run auto-generates)
- **fail2ban state** → `fail2ban/`
- **Logs** → `bastion-logs` named volume (shared with Promtail sidecar)

## Logging & Centralized Collection

Auth logs are written to `/var/log/auth.log` inside the container via rsyslog.
The `bastion-logs` named volume makes this accessible to the Promtail sidecar.

**Current state:** Logs visible via `docker logs bastion` (entrypoint tails auth.log).

**When Loki is ready:** Uncomment the `promtail` service in `docker-compose.yml`.
The `promtail.yml` config is already in the repo — it scrapes auth.log and ships
to `http://loki:3100`. Update the URL if Loki runs on a different host/port.

`bastion-stats` outputs JSON for polling-based monitoring:
```bash
docker exec bastion bastion-stats
# {"currently_banned":0,"total_banned":12,"total_failed":47,"timestamp":"..."}
```

## Aliases

Source `bastion-aliases.sh` in your dotfiles:

```bash
bastion-status   # fail2ban sshd jail status
bastion-bans     # Current bans with timestamps
bastion-log      # Tail auth.log (via docker logs)
bastion-stats    # JSON stats snapshot
bastion-shell    # Shell into container
bastion-unban    # Unban an IP
```

## Known Issues

### OrbStack Source IP (127.0.0.1)

All inbound connections show as 127.0.0.1 in auth.log. OrbStack proxies
port-mapped traffic through its internal VM, rewriting the source address
(GitHub issues #710, #1727). fail2ban's `ignoreip` includes 127.0.0.1/8
to prevent it from banning everyone.

**Fix:** WireGuard tunnel from the firewall to the bastion's wg0 interface.
The compose already has `cap_add: NET_ADMIN` and the container can use
`wireguard-go` (userspace, no kernel module).

### Alpine musl DNS

musl libc sends A and AAAA queries simultaneously; if AAAA returns NXDOMAIN
it can fail the whole lookup. The `dns_search` directive in compose handles
short name resolution cleanly — no local.d hacks needed.

## Gotchas

- **Account lock:** Alpine locks new accounts by default. The Dockerfile uses
  `passwd -d <user>` to unlock. If you ever rebuild the user, remember this —
  `passwd -u` may refuse with a warning; `passwd -d` is the reliable fix.
- **sshd -e flag:** Do NOT add `-e` to sshd. It sends logs to stderr instead
  of syslog, which breaks fail2ban's log parsing.
- **sshd-ddos jail:** Disabled in jail.local. Alpine's default causes errors.
- **Host key warning after rebuild:** If you regenerate host keys, clients
  will get a MITM warning. Run `ssh-keygen -R "[host]:22222"` on the client.

## Environment Variables

See [`.env.example`](.env.example) for the full list. Key variables:

| Variable    | Description                             |
|-------------|-----------------------------------------|
| `DATA_PATH` | Host path for persistent container data |
