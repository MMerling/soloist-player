# Soloist player

Turns a Raspberry Pi into a Spotify speaker using Spotify's Soloist player,
with an optional touchscreen page. Not affiliated with Spotify.

Tested on a Raspberry Pi 3B with Debian 13 (trixie), a USB DAC and the 7-inch
800x480 DSI touchscreen. Other setups may need changes.

## You need

- A Raspberry Pi running a 64-bit system
- Your own Soloist API key from Spotify
- Optional: a USB DAC and a touchscreen

## Install

Copy this folder to the Pi. If your screen needs settings (see below), do those
first. Then, as your normal user:

```bash
./install.sh
```

It asks for your API key and a speaker name. To install only some parts, name
them, such as `./install.sh player` for a Pi with no screen:

| Part | Service | What it does |
|---|---|---|
| `player` | `soloist` | Plays music and keeps Soloist updated |
| `ui` | `soloist-kiosk` | Shows `index.html` full screen |
| `screen` | `soloist-screen` | Turns the screen on while playing, off otherwise |

`ui` and `screen` need the player on the same Pi. `screen` is skipped if the
Pi can't control the screen's backlight, as with most HDMI screens.

Run the script again after changing any file. It doesn't remove parts you leave
out; to turn one off:

```bash
systemctl --user disable --now soloist-kiosk
```

## Settings

These files are on the Pi, not in this repo:

- `~/.soloist-key`: your API key. Soloist also saves a copy in its data folder.
- `~/.soloist-name`: the speaker name shown in Spotify.

After changing either, run `systemctl --user restart soloist`.

**Audio output:** run `wpctl status`, then `wpctl set-default <ID>`.

## Screen settings

The installer never changes the screen's size, rotation or touch settings. They
are in the Pi's own boot files, and the page adapts to the screen's size. If
your screen already looks right, skip this.

As an example, this is for the 7-inch DSI touchscreen mounted upside down:

1. In `/boot/firmware/config.txt`, comment out `display_auto_detect=1` and add
   this line, which flips the touch input:

   ```text
   dtoverlay=vc4-kms-dsi-7inch,invx,invy
   ```

2. At the end of the single line in `/boot/firmware/cmdline.txt`, add a space
   and this, which flips the picture:

   ```text
   video=DSI-1:800x480@60,rotate=180
   ```

3. Reboot.

## Updates

The player restarts every 14 days, and downloads a new version at start if its
copy is over a week old. If a version expires, it updates straight away.

## Logs

```bash
journalctl --user -u soloist -u soloist-kiosk -u soloist-screen -n 50
```

Logs include your Spotify username and what you played, so check them before
sharing.

## Contributing

Run this once per clone to block commits that contain an API key:

```bash
git config core.hooksPath .githooks
```

## License

[MIT](LICENSE). This covers the files here, not Soloist itself.
