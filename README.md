# archbox — a persistent Arch Linux "machine" in Docker (WSL2 / WSLg)

An Arch Linux container that stays running in the background like a real
machine, can launch GUI apps that pop up directly on your Windows desktop,
has working audio, and comes with **yay** ready to install anything from the AUR.

It relies on **WSLg** (built into WSL2 on Windows 10 22H2+/Windows 11), which
already runs an X11/Wayland compositor and a PulseAudio server on the host
side — this container just connects to those.

## Prerequisites

- Windows 11 (or Windows 10 with WSLg) with WSL2 set up.
- Docker available **inside your WSL2 shell** — either:
  - Docker Desktop with WSL2 integration enabled for your distro, or
  - Docker Engine installed natively inside the WSL2 distro.
- Run all commands below **from a WSL2 terminal**, not PowerShell/cmd.exe —
  that's where `$DISPLAY`, `$WAYLAND_DISPLAY`, `$XDG_RUNTIME_DIR`, and
  `$PULSE_SERVER` are already set up for you by WSLg.

## Build & start

```bash
cd archbox
docker compose up -d --build
```

This builds the image once and starts the container detached, set to
`restart: unless-stopped` — so it survives `wsl --shutdown`/reboots as long
as Docker itself is running, and you don't need to rebuild it each time.

## Using it

Get a shell:

```bash
docker exec -it archbox bash
```

Launch a GUI app from your WSL shell (it'll appear as a normal window):

```bash
docker exec -it archbox xterm
docker exec -it archbox glxgears      # tests OpenGL
```

Install anything from the official repos or the AUR:

```bash
docker exec -it archbox bash -lc 'sudo pacman -S firefox'
docker exec -it archbox bash -lc 'yay -S visual-studio-code-bin'
```

Test audio:

```bash
docker exec -it archbox bash -lc 'speaker-test -t sine -f 440 -c 2'
# Ctrl+C to stop
```

Stop / restart the machine (your home directory and installed AUR/pacman
state inside it persist via the `archbox_home` volume):

```bash
docker compose stop
docker compose start
```

Tear it down completely (you'll lose the home volume too unless you skip `-v`):

```bash
docker compose down        # keeps the archbox_home volume
docker compose down -v     # also deletes it
```

## Notes & troubleshooting

- **GPU acceleration**: `glxgears`/`glxinfo` should report direct rendering
  via Mesa's D3D12 (dozen) driver. If `glxinfo | grep "direct rendering"`
  says `No`, double check `/usr/lib/wsl` and `/dev/dxg` exist on your host
  WSL distro (`ls /usr/lib/wsl`, `ls /dev/dxg`) — if they're missing, update
  WSL (`wsl --update`) and your GPU driver.
- **Hardware video decode/encode** (VA-API) needs extra device mounts that
  aren't included by default. If you want it, add to `docker-compose.yml`:
  ```yaml
    devices:
      - /dev/dxg
      - /dev/dri/card0
      - /dev/dri/renderD128
  ```
  and install `libva-mesa-driver` (already included) plus set
  `LIBVA_DRIVER_NAME=d3d12` in the environment.
- **No sound**: confirm the socket exists from your WSL shell with
  `ls /mnt/wslg/PulseServer`. If it's missing, WSLg's audio service crashed —
  run `wsl --shutdown`, wait a few seconds, reopen your WSL terminal.
- **Window doesn't appear**: confirm `echo $DISPLAY` and
  `echo $WAYLAND_DISPLAY` are non-empty in the WSL shell you ran
  `docker compose up` from — these are passed into the container at
  container-start time, so if you change them you need to `docker compose
  up -d` again to pick up new values.
- The default user is `dev` (uid 1000) with passwordless `sudo`, and `yay`
  is already on the `PATH`.
