# Soloist player

Spotify Soloist on a Raspberry Pi, with an optional touchscreen page.

## Install

On the Pi, as your normal user:

```bash
./install.sh
```

Or name only the parts you want:

| Part | Service | What it does |
|---|---|---|
| `player` | `soloist` | Plays music and keeps Soloist updated |
| `ui` | `soloist-kiosk` | Shows `index.html` full screen |
| `screen` | `soloist-screen` | Turns the screen on while playing, off otherwise |

For example, `./install.sh player` for a Pi with no screen. `ui` and `screen`
need the player running on the same Pi. Run the script again after changing any
file. It doesn't remove parts you leave out; to turn one off:

```bash
systemctl --user disable --now soloist-kiosk
```

The API key is stored in `~/.soloist-key` on the Pi, never in this repo.
Change the speaker name at the top of `soloist.sh`.

## Once per new Pi

- **USB DAC:** run `wpctl status`, then `wpctl set-default <ID>`.
- **7-inch DSI screen mounted upside down:** in `/boot/firmware/config.txt`,
  comment out `display_auto_detect=1` and add
  `dtoverlay=vc4-kms-dsi-7inch,invx,invy`. Add
  `video=DSI-1:800x480@60,rotate=180` to the end of the single line in
  `/boot/firmware/cmdline.txt`. Then reboot.

## Logs

```bash
journalctl --user -u soloist -u soloist-kiosk -u soloist-screen -n 50
```

`ps` and `systemctl status` can show the API key, so don't share their output.

## Updates

The player restarts every 14 days, and downloads a new version at start if its
copy is over a week old. If a version expires, it updates straight away.

## Working on this repo

Run this once per clone to block commits containing the API key:

```bash
git config core.hooksPath .githooks
```
