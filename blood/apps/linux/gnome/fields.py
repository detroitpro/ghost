"""Two windows to dictate into.

Reads which field to focus from standard input, and writes what they hold to a file.
"""

import json
import os
import sys

import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gio, GLib, Gtk  # noqa: E402

fields = {}


def save(*_):
    text = {name: field.get_text() for name, field in fields.items()}
    for name, field in fields.items():
        inside = field.get_root().get_focus()
        if (
            field.get_root().is_active()
            and inside
            and (inside is field or inside.is_ancestor(field))
        ):
            text["keyboard"] = name
    GLib.file_set_contents(sys.argv[1], json.dumps(text).encode())


def follow(file, _condition):
    # Not readline: it would take in two lines and give one.
    for name in os.read(file, 4096).decode().split():
        if name == "clear":
            for field in fields.values():
                field.set_text("")
        elif name == "begun":
            # Someone wrote this, and went back into the middle.
            fields["text"].set_text("They say is true.")
            fields["text"].set_position(len("They say"))
        elif name == "restless":
            # The same field announces itself again, as Electron apps do all the time.
            hints = fields["text"].get_input_hints() ^ Gtk.InputHints.WORD_COMPLETION
            fields["text"].set_input_hints(hints)
        else:
            fields[name].grab_focus()
            fields[name].get_root().present()
    return True


def start(app):
    for title, names in (("Notes", ("text", "password")), ("Chat", ("chat",))):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        for name in names:
            fields[name] = Gtk.PasswordEntry() if name == "password" else Gtk.Entry()
            fields[name].connect("changed", save)
            box.append(fields[name])
        window = Gtk.ApplicationWindow(application=app, title=title, child=box, default_width=500)
        window.connect("notify::is-active", save)
        window.connect("notify::focus-widget", save)
        window.present()
    GLib.io_add_watch(sys.stdin.fileno(), GLib.PRIORITY_DEFAULT, GLib.IO_IN, follow)


app = Gtk.Application(application_id="dev.ghost.Fields", flags=Gio.ApplicationFlags.NON_UNIQUE)
app.connect("activate", start)
app.run()
