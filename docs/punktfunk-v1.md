# punktfunk on Steam Headless v1 (legacy, Debian + XFCE)

This fork streams with [punktfunk](https://git.unom.io/unom/punktfunk) instead of Sunshine.

## How it works

punktfunk cannot capture an X11 desktop, so it does not stream the XFCE desktop. Instead it runs with
`PUNKTFUNK_COMPOSITOR=gamescope`: when a client connects, the host starts a **headless gamescope** at the
client's resolution and refresh rate, running `PUNKTFUNK_GAMESCOPE_APP` (default `steam -gamepadui`,
Steam Big Picture). The XFCE desktop stays available through noVNC (port 8083) for administration.

Steam allows only one instance, so Steam no longer autostarts on the desktop while punktfunk is
enabled (`PUNKTFUNK_STEAM_ON_DESKTOP=false`). Quit Steam on the desktop before you connect a client.

Audio now runs on **PipeWire** (`pipewire`, `wireplumber`, `pipewire-pulse`) instead of the PulseAudio
daemon. `pipewire-pulse` serves the same socket (`/tmp/pulse/pulse-socket`), so PulseAudio clients and
the noVNC audio stream keep working.

## Variables

| Variable | Default | What it does |
|---|---|---|
| `ENABLE_PUNKTFUNK` | `true` | Runs `punktfunk-host` and the web console. |
| `ENABLE_SUNSHINE` | `false` | Rollback: set `ENABLE_PUNKTFUNK=false` and `ENABLE_SUNSHINE=true`. Both cannot run at once (same ports). |
| `PUNKTFUNK_COMPOSITOR` | `gamescope` | Backend; keep `gamescope` in this container. |
| `PUNKTFUNK_GAMESCOPE_APP` | `steam -gamepadui` | What each client's gamescope runs. |
| `PUNKTFUNK_STEAM_ON_DESKTOP` | `false` | Also autostart Steam on the XFCE desktop. |
| `PUNKTFUNK_WEB_PASSWORD` | empty | Web console login. Empty: generated in `~/.config/punktfunk/web-password`. |
| `PUNKTFUNK_GAMESTREAM` | unset | `1` lets Moonlight connect (trusted LAN only). |

Any other `PUNKTFUNK_*` setting from the [configuration reference](https://docs.punktfunk.unom.io/docs/configuration)
can be passed as a container variable or written in `/home/default/.config/punktfunk/host.env`.
Container variables win over `host.env`.

## Ports (host network)

| Port | What |
|---|---|
| 9777/udp | punktfunk stream (QUIC: control, video, audio) |
| 47990/tcp | management API |
| 47992-47993/tcp | web console (https) and plugin pages |
| 5353/udp | mDNS discovery |
| 47984, 47989, 48010/tcp, 47998-48000/udp | only with `PUNKTFUNK_GAMESTREAM=1` |

## Unraid

1. Install the Nvidia-Driver and uinput plugins (see [unraid.md](./unraid.md)).
2. punktfunk's gamescope needs NVIDIA's DRM modesetting. Enable it on the Unraid host, then reboot:
   ```sh
   echo "options nvidia-drm modeset=1" >> /boot/config/modprobe.d/nvidia.conf
   ```
3. Copy [`templates/unraid/steam-headless-punktfunk-v1.xml`](../templates/unraid/steam-headless-punktfunk-v1.xml) to
   `/boot/config/plugins/community.applications/private/steam-headless-punktfunk/` and install it from
   **Apps → Private Apps**. It pulls `ghcr.io/spaghetti-engineer/steam-headless-punktfunk:v1`, built by
   `.github/workflows/build_punktfunk.yml`.
4. Open `https://<unraid-ip>:47992`, sign in (password from the variable or from
   `/mnt/user/appdata/steam-headless-punktfunk/home/.config/punktfunk/web-password`) and pair a client with its PIN.

## Logs

`/home/default/.cache/log/punktfunk.log`, `punktfunk.err.log`, `punktfunk-web.log`, `pipewire*.log`.
