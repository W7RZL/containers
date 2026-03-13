# ACME Challenge Container

Lightweight Alpine container running NGINX + SFTP-only OpenSSH to serve
Let's Encrypt HTTP-01 challenges for a custom domain.

Designed for environments where a pfSense firewall handles ACME certificate
renewal and needs a container to receive challenge files via SFTP and serve
them over HTTP.

```
pfSense ACME client
  ├── SFTP challenge files → container:2222 → /home/acme/cert/.well-known/acme-challenge/
  └── HTTP-01 verifier hits → container:80   → NGINX serves challenge files
```

## Prerequisites

- Docker and Docker Compose
- pfSense with the ACME package installed
- A domain with HTTP traffic routable to this container (e.g., via HAProxy)

## Setup

1. Create persistent data directories:

   ```bash
   mkdir -p ${DATA_DIR}/ssh-keys
   mkdir -p ${DATA_DIR}/cert/.well-known/acme-challenge
   ```

2. Copy and edit the environment file:

   ```bash
   cp .env.example .env
   # Edit .env — set paths and ACME_PASSWORD to match your pfSense config
   ```

3. Build and start:

   ```bash
   docker compose up -d --build
   ```

4. Test SFTP access:

   ```bash
   sftp -P 2222 acme@localhost
   # Should drop you into /cert due to chroot
   ```

5. Test HTTP serving:

   ```bash
   # Create a test challenge file via your configured data directory
   echo "test" > /path/to/data/cert/.well-known/acme-challenge/test.txt
   curl http://localhost/.well-known/acme-challenge/test.txt
   rm /path/to/data/cert/.well-known/acme-challenge/test.txt
   ```

## pfSense Configuration

### ACME Package (Services → Acme → Certificates)

Configure the webroot method for your domain:

| Field    | Value                                    |
|----------|------------------------------------------|
| Server   | `sftp://<CONTAINER_HOST>:2222`           |
| Username | `acme`                                   |
| Password | (set in `.env`)                          |
| Folder   | `/cert/.well-known/acme-challenge/`      |

> **Note:** The folder path starts at `/cert/` rather than `/home/acme/cert/`
> because the container chroots the `acme` user to `/home/acme`.

### HAProxy (Services → HAProxy)

Add a backend server pointing to the container host on port 80 so that
inbound HTTP-01 verification requests reach NGINX.

## Ports

| Port | Protocol | Purpose                    |
|------|----------|----------------------------|
| 80   | HTTP     | ACME challenge responses   |
| 2222 | SSH/SFTP | pfSense uploads challenges |

## Persistent Data

Stored at `${DATA_DIR}` (see `.env`):

- `ssh-keys/` — SSH host keys (survive container rebuilds)
- `cert/` — Challenge webroot (NGINX serves from here)

## Environment Variables

See [`.env.example`](.env.example) for the full list. Key variables:

| Variable         | Description                              |
|------------------|------------------------------------------|
| `DATA_DIR`       | Host path for persistent container data  |
| `ACME_PASSWORD`  | SFTP password for the `acme` user        |
