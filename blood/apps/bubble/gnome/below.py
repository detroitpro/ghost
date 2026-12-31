"""A native Wayland window that fills the screen and writes down the clicks and keys it gets."""

import sys

import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk  # noqa: E402

log = open(sys.argv[1], "a", buffering=1)


def activate(app: Gtk.Application) -> None:
    window = Gtk.ApplicationWindow(application=app, title="below")
    window.maximize()
    box = Gtk.Box(hexpand=True, vexpand=True)
    click = Gtk.GestureClick()
    click.connect("pressed", lambda _g, _n, x, _y: log.write(f"click {x:.0f}\n"))
    box.add_controller(click)
    keys = Gtk.EventControllerKey()
    keys.connect("key-pressed", lambda _c, key, *_: log.write(f"key {key}\n") and False)
    window.add_controller(keys)
    window.set_child(box)
    window.present()
    log.write(f"backend {type(window.get_display()).__name__}\n")


app = Gtk.Application(application_id="dev.ghost.below")
app.connect("activate", activate)
app.run([])
