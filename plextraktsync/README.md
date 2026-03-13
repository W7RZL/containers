# PlexTraktSync

Syncs Plex watch history with Trakt.tv using
[PlexTraktSync](https://github.com/Taxel/PlexTraktSync). Runs one container
per user in `watch` mode for real-time sync.

## Setup

1. Copy and edit the environment file:

   ```bash
   cp .env.example .env
   # Edit .env — set DATA_PATH
   ```

2. Run interactive setup for each user:

   ```bash
   docker compose run --rm <ServiceName>
   # Follow the prompts to authenticate with Plex and Trakt
   ```

3. Start in watch mode:

   ```bash
   docker compose up -d
   ```

## Adding Users

Each Plex user (admin or managed) gets their own service in
`docker-compose.yml` with an independent config directory. Copy an existing
service block, update the name and container path, then run the interactive
setup.

## Environment Variables

| Variable    | Description                             |
|-------------|-----------------------------------------|
| `DATA_PATH` | Host path for persistent container data |
