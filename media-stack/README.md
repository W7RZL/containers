# Media Stack

Automated media management with VPN-protected downloads, integrated with Plex
and Trakt.tv.

## Architecture

```
Trakt.tv (user adds show)
    ↓
Sonarr/Radarr (monitors Trakt list, searches for releases)
    ↓
Prowlarr (searches indexers)
    ↓
Transmission (downloads via VPN)
    ↓
Sonarr/Radarr (renames, moves to Plex library)
    ↓
Plex (detects new media, available to watch)
```

## Services

| Service      | Port | Purpose                          |
|--------------|------|----------------------------------|
| Gluetun      | —    | VPN tunnel (PIA OpenVPN)         |
| Transmission | 9091 | Download client (behind VPN)     |
| Prowlarr     | 9696 | Indexer manager                  |
| Sonarr       | 8989 | TV show management               |
| Radarr       | 7878 | Movie management                 |
| Readarr      | 8787 | Book/audiobook management        |
| Bazarr       | 6767 | Subtitle management              |

## Setup

### 1. Prepare directories

```bash
# Config data
mkdir -p ${DATA_PATH}/{gluetun,transmission/config,prowlarr,sonarr,radarr,readarr,bazarr}

# Downloads (fast storage recommended)
mkdir -p ${DOWNLOADS_PATH}/{complete,incomplete}

# Media library (where Plex reads from)
mkdir -p ${MEDIA_PATH}/{tv,movies,books}
```

### 2. Configure environment

```bash
cp .env.example .env
# Edit .env with your VPN credentials, Transmission web UI password, and paths
```

### 3. Make the port update script executable

```bash
chmod +x update-port.sh
```

### 4. Start the stack

```bash
docker compose up -d
```

### 5. Verify VPN is working

```bash
# Should show VPN provider's IP, not your home IP
docker exec gluetun wget -qO- https://ipinfo.io
```

### 6. Verify port forwarding

```bash
# Check the forwarded port gluetun received from VPN provider
docker exec gluetun cat /tmp/gluetun/forwarded_port

# Check Transmission is using it (look for "peer-port" in output)
docker exec gluetun wget -qO- http://127.0.0.1:9091/transmission/rpc 2>&1 | head
```

### 7. Configure services (first-time setup)

Do these in order — each service connects to the ones configured before it.

#### Prowlarr (http://\<host\>:9696)
1. Add indexers (search for your preferred ones)
2. Settings → Apps → Add Sonarr, Radarr, and Readarr
   - Sonarr: `http://sonarr:8989`
   - Radarr: `http://radarr:7878`
   - Readarr: `http://readarr:8787`
   - Get API keys from each app's Settings → General

#### Transmission (http://\<host\>:9091)
- Should work out of the box with credentials from `.env`
- Port forwarding is handled automatically by gluetun + `update-port.sh`

#### Sonarr (http://\<host\>:8989)
1. Settings → Media Management → Add Root Folder: `/tv`
2. Settings → Download Clients → Add Transmission
   - Host: `gluetun` (Transmission shares gluetun's network)
   - Port: `9091`
   - Username/Password: from your `.env`
3. Settings → Connect → Add Plex Media Server
   - Host: your Plex server IP
   - Plex will rescan when new episodes arrive
4. Settings → Import Lists → Add Trakt List (see Trakt section below)

#### Radarr (http://\<host\>:7878)
1. Settings → Media Management → Add Root Folder: `/movies`
2. Settings → Download Clients → Add Transmission (same as Sonarr)
3. Settings → Connect → Add Plex Media Server
4. Settings → Import Lists → Add Trakt List

#### Readarr (http://\<host\>:8787)
1. Settings → Media Management → Add Root Folder: `/books`
2. Settings → Download Clients → Add Transmission (same as above)

#### Bazarr (http://\<host\>:6767)
1. Settings → Sonarr → Enable, URL `http://sonarr:8989`, add API key
2. Settings → Radarr → Enable, URL `http://radarr:7878`, add API key
3. Settings → Languages → Configure subtitle languages

## Trakt.tv Integration

Trakt lists let non-technical household members request media easily.

### Initial Setup

1. Create Trakt.tv accounts (one per household member)
2. Get a Trakt API application:
   - Go to https://trakt.tv/oauth/applications
   - Create a new application
   - Redirect URI: `urn:ietf:wg:oauth:2.0:oob`
   - Note the Client ID

### Add Trakt Lists to Sonarr

1. Settings → Import Lists → Add → Trakt List
2. Authenticate with a Trakt account
3. Choose which list to monitor (Watchlist or a custom list)
4. Set quality profile and root folder (`/tv`)
5. Monitor: "All Episodes" or "First Season"
6. Repeat for each Trakt account

### Add Trakt Lists to Radarr

Same steps — Settings → Import Lists → Add → Trakt List. Add one per
Trakt account.

### How It Works for Users

1. User goes to trakt.tv (or uses the Trakt app)
2. Searches for a show or movie
3. Adds it to their watchlist
4. Within a few hours, Sonarr/Radarr picks it up automatically
5. Downloads via Transmission through VPN
6. Appears in Plex

No technical knowledge needed — just "add to watchlist."

## Port Forwarding

PIA assigns a dynamic forwarded port when gluetun connects. The
`update-port.sh` script handles passing this to Transmission automatically:

1. Gluetun connects to PIA and enables port forwarding
2. PIA assigns a port (e.g., 48291)
3. Gluetun runs `update-port.sh 48291`
4. The script calls Transmission's RPC API to set `peer-port` to 48291
5. Transmission advertises this port to peers for better connectivity

The port persists for 60 days as long as the gluetun data directory is
preserved. If it changes (e.g., server switch), the script runs again
automatically.

## Volume Mapping Strategy

Downloads land on fast storage, and Sonarr/Radarr/Readarr copy + rename
completed files to the media library where Plex reads from. The download
is then cleaned up automatically.

```
${DOWNLOADS_PATH}/
├── complete/
└── incomplete/

${DATA_PATH}/
├── gluetun/
├── transmission/
├── prowlarr/
├── sonarr/
├── radarr/
├── readarr/
└── bazarr/

${MEDIA_PATH}/
├── tv/                   → /tv in Sonarr, Bazarr
├── movies/               → /movies in Radarr, Bazarr
└── books/                → /books in Readarr
```

If downloads and media are on different volumes, Sonarr/Radarr will
copy+delete rather than hard-link. This means brief temporary double disk usage
during the copy (one file at a time), which is fine.

## Monitoring

```bash
# Check VPN status and public IP
docker exec gluetun wget -qO- https://ipinfo.io

# Check forwarded port
docker exec gluetun cat /tmp/gluetun/forwarded_port

# Check all services are running
docker compose ps

# View logs for a specific service
docker compose logs -f sonarr

# View gluetun logs (VPN connection, port forwarding)
docker compose logs -f gluetun

# Restart a service
docker compose restart sonarr
```

## Notes

- Only Transmission routes through the VPN (via gluetun's network stack)
- The *arr apps connect to Transmission at `gluetun:9091`
- Gluetun has a built-in health check; Transmission won't start until VPN is up
- Multiple Trakt accounts are supported — add a separate import list per account

## Environment Variables

See [`.env.example`](.env.example) for the full list. Key variables:

| Variable          | Description                                  |
|-------------------|----------------------------------------------|
| `DATA_PATH`       | Host path for persistent container configs   |
| `DOWNLOADS_PATH`  | Host path for Transmission downloads         |
| `MEDIA_PATH`      | Host path for Plex media library             |
| `PIA_USERNAME`    | VPN provider username                        |
| `PIA_PASSWORD`    | VPN provider password                        |
| `TRANSMISSION_USER` | Transmission web UI username              |
| `TRANSMISSION_PASS` | Transmission web UI password              |
