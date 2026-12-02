# punktfunk on Steam Headless v2

This fork replaces Sunshine with [punktfunk](https://git.unom.io/unom/punktfunk). The default image is
built on **Steam Headless v2** (`josh5/steam-headless:2`: Fedora 44, KDE Plasma 6 on Wayland, systemd,
Desktop and Gaming Mode) by [`Dockerfile.v2`](../Dockerfile.v2). The older Debian/XFCE flavour is
described in [punktfunk-v1.md](./punktfunk-v1.md).

## How it works

- Steam Headless v2 runs one headless KWin (`kwin_wayland --virtual`). punktfunk streams that session
  through KWin's own protocols: each client gets **its own virtual display** at its resolution and
  refresh rate. With the default topology the stream becomes the only screen while you play, so Desktop
  Mode and Gaming Mode (gamescope running inside KWin) both show up in the stream.
- Two system units run as the `steamheadless` user, next to Steam Headless's own services:
  - `steam-headless-punktfunk.service`: `punktfunk-host serve`, started once KWin is ready.
  - `steam-headless-punktfunk-web.service`: the web console on `https://<host>:47992`.
- Like Sunshine in v2, punktfunk stays idle until the Steam Headless first-run setup (SHUI on port 8483)
  is complete.
- Sunshine is installed but does not start while punktfunk is enabled (they share port 47990).

`steam-headless-init` clears the environment before starting systemd, so the image's entrypoint
(`steam-headless-punktfunk-entry`) first saves every `PUNKTFUNK_*` variable to
`/etc/steam-headless-punktfunk/environment` for the units to read.

## Variables

| Variable | Default | What it does |
|---|---|---|
| `ENABLE_PUNKTFUNK` | `true` | `false` turns punktfunk off and Sunshine back on. |
| `PUNKTFUNK_WEB_PASSWORD` | empty | Web console login. Empty: generated in `~/.config/punktfunk/web-password`. |
| `PUNKTFUNK_GAMESTREAM` | unset | `1` lets Moonlight connect (trusted LAN only). |
| other `PUNKTFUNK_*` | | Any setting from the [configuration reference](https://docs.punktfunk.unom.io/docs/configuration). |

Settings changed in the web console are saved in `/home/steamheadless/.config/punktfunk/host.env`.
Container variables win over that file. `ENCODER_RENDER_DEVICE` from Steam Headless also picks
punktfunk's GPU, unless `PUNKTFUNK_RENDER_NODE` is set.

## Ports (host network)

| Port | What |
|---|---|
| 8483/tcp+udp | Steam Headless UI (first-run setup, browser desktop) |
| 9777/udp | punktfunk stream (QUIC: control, video, audio) |
| 47990/tcp | punktfunk management API |
| 47992-47993/tcp | punktfunk web console (https) and plugin pages |
| 5353/udp | mDNS discovery |
| 47984, 47989, 48010/tcp, 47998-48000/udp | only with `PUNKTFUNK_GAMESTREAM=1` |

## Unraid

1. Prepare the host as in the Steam Headless v2 docs:
   [Unraid host preparation](https://steamheadless.com/docs/installation/host-preparation/unraid)
   (Nvidia-Driver plugin, `nvidia_drm.modeset=1`, inotify and `vm.max_map_count` limits).
2. Copy [`templates/unraid/steam-headless-punktfunk.xml`](../templates/unraid/steam-headless-punktfunk.xml) to
   `/boot/config/plugins/community.applications/private/steam-headless-punktfunk/` and install it from
   **Apps → Private Apps**. It pulls `ghcr.io/spaghetti-engineer/steam-headless-punktfunk:2`.
   Keep appdata on a cache pool (`/mnt/cache/...`) and games on a direct disk, never `/mnt/user/...`.
3. Open `https://<unraid-ip>:8483` and finish the Steam Headless first-run setup.
4. Open `https://<unraid-ip>:47992`, sign in and pair a client with its PIN.

Moving from the v1 image: v2 uses a different home (`/home/steamheadless`) and a different layout, so
start it with new appdata folders rather than reusing the v1 home.

## Logs

`journalctl -u steam-headless-punktfunk -u steam-headless-punktfunk-web` in the container's console
(the journal is also kept in the `System Journal` path).

## Startup scripts of your own

v2 no longer runs `~/init.d` scripts. Use a systemd user unit in `~/.config/systemd/user/` instead.
