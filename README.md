# Containers

Container definitions for services running in my homelab with [OrbStack](https://orbstack.dev).

## Services

| Directory | Description |
|-----------|-------------|
| [acme-challenge](acme-challenge/) | NGINX + SFTP server for Let's Encrypt HTTP-01 challenges via pfSense |
| [bastion](bastion/) | SSH jump host with fail2ban and rsyslog |
| [dashboard](dashboard/) | NGINX landing page linking to all container services |
| [media-stack](media-stack/) | arr service stack |
| [plextraktsync](plextraktsync/) | Syncs Plex watch history with Trakt.tv per user |
| [solar-announce](solar-announce/) | Scrapes solar production data at sunset, announces via Home Assistant TTS and email |

## Configuration

All sensitive and environment-specific values live in `.env` files.
Each service includes a `.env.example` with the required variables and safe defaults.

## Repository Layout

```
containers/
├── acme-challenge/     # ACME HTTP-01 challenge responder
├── bastion/            # SSH bastion host
├── dashboard/          # Service landing page
├── media-stack/        # *arr apps + Transmission + VPN
├── plextraktsync/      # Plex ↔ Trakt sync
└── solar-announce/     # Solar production reporter
```
