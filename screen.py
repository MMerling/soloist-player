#!/usr/bin/python3
"""Turns the screen on while this Pi is playing, and off otherwise."""
import asyncio
import glob
import json
import sys

import websockets

URI = "ws://127.0.0.1:9090"
BACKLIGHTS = "/sys/class/backlight/*/bl_power"

screen_on = None


def set_screen(on):
    global screen_on
    if on == screen_on:
        return
    paths = glob.glob(BACKLIGHTS)
    if not paths:
        sys.exit("No controllable backlight found.")
    for path in paths:
        with open(path, "w") as f:
            f.write("0" if on else "1")  # 0 = on, 1 = off
    screen_on = on
    print("Screen", "on" if on else "off", flush=True)


async def watch():
    active, status = False, "paused"
    async with websockets.connect(URI) as ws:
        print("Connected to Soloist", flush=True)
        await ws.send(json.dumps({"type": "command", "command": "get_state"}))
        async for message in ws:
            data = json.loads(message)
            player = data.get("player_state")
            player = player if isinstance(player, dict) else {}
            if "is_active" in data or player:
                active = bool(data.get("is_active", player.get("is_active")))
            status = (data.get("status") or data.get("playback_status")
                      or player.get("status") or status)
            set_screen(active and status in ("playing", "buffering"))


async def main():
    while True:
        try:
            await watch()
        except (OSError, ValueError, websockets.WebSocketException) as e:
            print("Soloist connection:", e, flush=True)
        set_screen(False)
        await asyncio.sleep(3)


if __name__ == "__main__":
    asyncio.run(main())
