<h1 align="center">Snowhush, patched for a Quickshell config</h1>

<p align="center">Snow on a Hyprland desktop that settles on the shell, too.</p>

This is a patched build of [Snowhush][upstream] by Mykhailo Bezruchko, made for my own Quickshell config on Hyprland. It is not a replacement for Snowhush and it is not meant for general use. For the real thing on macOS, Windows or any Linux desktop, use the [upstream app][upstream].

Upstream Snowhush lets snow, autumn leaves, rain or cherry blossom fall over the desktop and settle on the tops of windows. On Hyprland it can only see windows, though. A Quickshell bar, its panels and the desktop widgets are layer surfaces, which Hyprland reports as big mostly transparent boxes, so nothing ever lands on them. This fork lets the shell tell Snowhush where it actually draws, and lets the shell control Snowhush's settings.

Only the Linux app is changed. The macOS and Windows code is upstream's, untouched.

## What is different

**Snow settles on the shell.** The shell writes the shapes it draws to `$XDG_RUNTIME_DIR/snowhush-surfaces.json` and Snowhush treats every one of them as a window:

- Bar islands, open panels, drawers, the launcher, side panels and notification cards sit in front of every window.
- Desktop widgets sit behind every window, ordered from the top down.
- While the file is fresh, the snow reaches up over the strip Hyprland reserves for the bar, so it can land on the islands.
- Shell shapes skip upstream's 80 by 40 pixel minimum. Anything 8 by 4 pixels or larger that sits at least 2 pixels below the top of the display collects snow.
- A widget sitting a few pixels under another one is capped under it. The drift fills the gap and follows the rounded corners of the widget above instead of growing up behind it.

The shell rewrites the file every couple of seconds while it runs. A file older than 5 seconds is ignored, so without the shell Snowhush behaves exactly like upstream.

**Settings follow the file.** Snowhush checks `~/.config/snowhush/settings` every 0.4 seconds. Whatever changed is applied right away, as if it had been picked in the tray menu, and the tray menu is updated to match. That lets a shell's settings page or bar panel control Snowhush.

**Clearing on request.** Creating `$XDG_RUNTIME_DIR/snowhush-clear` blows away everything that has settled. Snowhush deletes the file again.

## The surfaces file

Any bar or shell can feed this build by writing `$XDG_RUNTIME_DIR/snowhush-surfaces.json`. On most systems that is `/run/user/1000/snowhush-surfaces.json`, where 1000 is your user id. The file looks like this:

```json
{
  "t": 1795292289032,
  "bodies": [
    { "id": "bar:workspaces", "x": 5, "y": 6, "w": 119, "h": 20, "r": 10, "front": true },
    { "id": "widget:lyrics", "x": 16, "y": 258, "w": 208, "h": 207, "r": 25, "front": false }
  ]
}
```

- `x`, `y`, `w` and `h` are logical pixels on the shared desktop, the same coordinates `hyprctl monitors` uses.
- `r` is the radius of the shape's corners.
- `front` is true for things drawn above windows and false for things drawn below them.
- `id` has to stay the same while a shape moves or resizes, so the snow on it is carried along.
- `t` is when the file was written. Snowhush goes by the file's modification time, so any value that changes on each write works.

Write the file whole, through a temporary file and a rename, and rewrite it at least every 2 seconds.

### Try it

This script pretends there is a floating bar 300 pixels wide and 40 pixels tall, 10 pixels in from the top left corner of the screen, and keeps telling Snowhush about it:

```bash
#!/usr/bin/env bash
file="$XDG_RUNTIME_DIR/snowhush-surfaces.json"

while true; do
  printf '{"t":%s,"bodies":[{"id":"my-bar","x":10,"y":10,"w":300,"h":40,"r":12,"front":true}]}\n' \
    "$EPOCHSECONDS" > "$file.tmp"
  mv "$file.tmp" "$file"
  sleep 1
done
```

1. Start Snowhush.
2. Run the script in a terminal.
3. Snow starts piling up along that invisible rectangle near the top left of the screen.
4. Change `x` or `y` in the script and run it again: the drift slides off and starts over in the new place.
5. Stop the script. About 5 seconds later the file counts as stale and the drift falls.

A real bar or shell does the same thing, just with its own shapes. Look up where each panel or widget actually sits on screen, list them under `bodies`, and write the file again whenever one of them moves, opens or closes, and at least every 2 seconds in between.

## Building

```sh
cd linux
cargo build --release
./target/release/snowhush
```

It needs Rust 1.85 or newer and the Wayland, xkbcommon and EGL development packages. The tray, the settings and everything else work as described upstream.

## License

Snowhush is released under the [PolyForm Noncommercial License 1.0.0][license], and this fork keeps that license and its copyright notice untouched in [LICENSE][license]. You may use, share and change it for any noncommercial purpose, but not sell it or anything built on it.

All credit for Snowhush itself goes to its author. If you like it, consider [sponsoring him][sponsor].

[upstream]: https://github.com/mbezruchko/Snowhush
[license]: LICENSE
[sponsor]: https://github.com/sponsors/mbezruchko
