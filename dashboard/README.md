# Dashboard

Simple landing page served by NGINX that links to all container services
running on the host. Built as a single static HTML file with no dependencies.

## Setup

```bash
docker compose up -d
```

Access at `http://<host>:8080`.

## How It Works

Links are generated dynamically using `window.location.hostname`, so the
page works regardless of whether you access it via IP or hostname. Each
card has a `data-port` attribute; JavaScript builds the full URL at load time.

## Customization

Edit `index.html` to add, remove, or reorder service cards. Each card follows
this pattern:

```html
<a class="card" data-port="8989" target="_blank">
  <span class="icon">📺</span>
  <span class="info">
    <span class="name">Sonarr</span>
    <span class="port">:8989</span>
  </span>
</a>
```

For services with a non-root path, add `data-path`:

```html
<a class="card" data-port="32400" data-path="/web" target="_blank">
```

## Ports

| Port | Purpose        |
|------|----------------|
| 8080 | Dashboard UI   |
