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

### Example for Quickshell

A shell keeps one writer that collects every shape and writes them all to the file together. Each panel or widget only has to say where it is. These three files are a complete, working Quickshell config showing the idea: a small floating pill near the top left of the screen that collects snow.

`SnowSurfaces.qml` is the writer. It runs once for the whole shell:

```qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Collects every SnowBody and writes them all to the one file Snowhush reads.
Singleton {
    id: root

    property var bodies: []
    function add(body) { bodies = bodies.concat([body]) }
    function remove(body) { bodies = bodies.filter(b => b !== body) }

    function collect() {
        const out = []
        for (const b of bodies) {
            const win = b.win
            if (!win || !win.visible || !win.screen || !b.target.visible) continue
            // where the window sits on its screen, from its anchors and margins
            const s = win.screen, a = win.anchors, m = win.margins
            const wx = a.left ? m.left : a.right ? s.width - win.width - m.right : (s.width - win.width) / 2
            const wy = a.top ? m.top : a.bottom ? s.height - win.height - m.bottom : (s.height - win.height) / 2
            // the shape's box inside the window, then on the shared desktop
            const r = win.mapFromItem(b.target, 0, 0, b.target.width, b.target.height)
            out.push({ id: b.name, x: s.x + wx + r.x, y: s.y + wy + r.y, w: r.width, h: r.height,
                       r: b.radius, front: b.front })
        }
        return out
    }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/snowhush-surfaces.json"
        preload: false
    }

    // 4 times a second: often enough to follow a panel opening, and well inside the 5 s Snowhush waits
    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: file.setText(JSON.stringify({ t: Date.now(), bodies: root.collect() }))
    }
}
```

`SnowBody.qml` goes inside anything that should collect snow:

```qml
import QtQuick
import Quickshell

// Put one inside anything that should collect snow: it reports its parent's box.
Item {
    id: body
    property string name           // has to be unique and stay the same
    property real radius: 0        // the parent's corner radius
    property bool front: true      // false for desktop widgets, which sit behind windows
    readonly property Item target: parent
    readonly property var win: QsWindow.window

    Component.onCompleted: SnowSurfaces.add(body)
    Component.onDestruction: SnowSurfaces.remove(body)
}
```

`shell.qml` is a bar using it:

```qml
import QtQuick
import Quickshell

ShellRoot {
    // a floating pill bar: transparent window, one rounded box 6 px down from the top
    PanelWindow {
        anchors { top: true; left: true; right: true }
        implicitHeight: 40
        color: "transparent"

        Rectangle {
            x: 10; y: 6
            width: 200; height: 28; radius: 14
            color: "#1e1e2e"

            SnowBody { name: "bar:pill"; radius: 14 }
        }
    }
}
```

Put the three files in a folder, run `quickshell -p` on that folder, and start Snowhush. Snow piles up on the pill. Change its `x` and the drift slides off and starts over in the new place. Quit Quickshell and about 5 seconds later the drift falls.

In a real shell, give every panel, drawer and widget its own `SnowBody`. For a desktop widget, set `front: false`. If a panel's drawn shape is not simply its parent's box, report the box it actually draws instead.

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
