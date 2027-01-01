"""Stands in for the desktop's portal, which asks the user in windows no test can click.

It says yes to everything, types through GNOME for real, and presses shortcuts when the test says
so. With `alone` as its argument there is no GNOME, and it keeps what was typed. It is a music
player too. Written from the portal's own documentation and from what GNOME 50 did with the Rust
version.
"""

import sys

from gi.repository import Gio, GLib

PORTAL = "org.freedesktop.portal"
MUTTER = "org.gnome.Mutter.RemoteDesktop"
PATH = "/org/freedesktop/portal/desktop"
NOTES = "org.freedesktop.Notifications"
NOTES_PATH = "/org/freedesktop/Notifications"
OPTIONS = '<arg type="a{sv}" direction="in"/>'
HANDLE = '<arg type="o" direction="out"/>'
SESSION = '<arg type="o" direction="in"/>'
TEXT = '<arg type="s" direction="in"/>'
NODE = Gio.DBusNodeInfo.new_for_xml(f"""<node>
<interface name="org.freedesktop.host.portal.Registry">
<method name="Register">{TEXT}{OPTIONS}</method>
</interface>
<interface name="{PORTAL}.GlobalShortcuts">
<method name="CreateSession">{OPTIONS}{HANDLE}</method>
<method name="BindShortcuts">
{SESSION}<arg type="a(sa{{sv}})" direction="in"/>{TEXT}{OPTIONS}{HANDLE}
</method>
</interface>
<interface name="{PORTAL}.RemoteDesktop">
<method name="CreateSession">{OPTIONS}{HANDLE}</method>
<method name="SelectDevices">{SESSION}{OPTIONS}{HANDLE}</method>
<method name="Start">{SESSION}{TEXT}{OPTIONS}{HANDLE}</method>
<method name="NotifyKeyboardKeysym">
{SESSION}{OPTIONS}<arg type="i" direction="in"/><arg type="u" direction="in"/>
</method>
</interface>
<interface name="{PORTAL}.Session"><method name="Close"/></interface>
<interface name="org.mpris.MediaPlayer2.Player"><method name="Pause"/><method name="Play"/>
<property name="PlaybackStatus" type="s" access="read"/></interface>
<interface name="{NOTES}">
<method name="Notify">{TEXT}<arg type="u" direction="in"/>{TEXT}{TEXT}{TEXT}
<arg type="as" direction="in"/>{OPTIONS}<arg type="i" direction="in"/>
<arg type="u" direction="out"/></method>
</interface>
<interface name="dev.ghost.Test">
<method name="Click">{TEXT}</method>
<method name="Press">{TEXT}<arg type="b" direction="in"/><arg type="b" direction="out"/></method>
<method name="Rebind">{TEXT}{TEXT}</method>
<method name="Seen"><arg type="as" direction="out"/></method>
<method name="Typed"><arg type="s" direction="out"/></method>
</interface>
</node>""")
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
apps, bound, seen = {}, {}, []
mutter = None
alone = "alone" in sys.argv
typed = []
player = {"PlaybackStatus": "Playing"}


def session(sender, options):
    path = f"{PATH}/session/{sender[1:].replace('.', '_')}/{options['session_handle_token']}"
    register(path, NODE.lookup_interface(f"{PORTAL}.Session"), on_call, None, None)
    return path


def keyboard():
    """GNOME's own way to type, which its real portal uses too."""
    global mutter
    if not mutter:
        mutter = bus.call_sync(
            MUTTER, "/org/gnome/Mutter/RemoteDesktop", MUTTER, "CreateSession", None, None, 0, -1
        )
        mutter = mutter.unpack()[0]
        bus.call_sync(MUTTER, mutter, f"{MUTTER}.Session", "Start", None, None, 0, -1)
    return mutter


def trigger(name, key):
    words = {"trigger_description": GLib.Variant("s", f"Press {key}")}
    return GLib.Variant("a(sa{sv})", [(name, words)])


def on_call(_bus, sender, path, interface, member, body, answer):
    args = body.unpack()
    results = {}
    if member == "Register":
        apps[sender] = args[0]
        return answer.return_value(None)
    if member == "Press":
        name, down = args
        # The newest first: a Ghost that started again doesn't say goodbye.
        for where, (owner, shortcut) in reversed(bound.items()):
            if shortcut == name:
                signal = GLib.Variant("(osta{sv})", (where, name, 0, {}))
                kind = "Activated" if down else "Deactivated"
                bus.emit_signal(owner, PATH, f"{PORTAL}.GlobalShortcuts", kind, signal)
                return answer.return_value(GLib.Variant("(b)", (True,)))
        return answer.return_value(GLib.Variant("(b)", (False,)))
    if member == "Rebind":
        # Someone chooses another key in the settings.
        for where, (owner, shortcut) in bound.items():
            if shortcut == args[0]:
                changed = GLib.Variant.new_tuple(GLib.Variant("o", where), trigger(*args))
                kind = f"{PORTAL}.GlobalShortcuts"
                bus.emit_signal(owner, PATH, kind, "ShortcutsChanged", changed)
        return answer.return_value(None)
    if member == "Notify":
        seen.append(f"notification: {args[3]}")
        return answer.return_value(GLib.Variant("(u)", (len(seen),)))
    if member == "Click":
        number = next(i for i, what in enumerate(seen, 1) if what.startswith("notification"))
        pressed = GLib.Variant("(us)", (number, args[0]))
        bus.emit_signal(None, NOTES_PATH, NOTES, "ActionInvoked", pressed)
        return answer.return_value(None)
    if member == "Seen":
        return answer.return_value(GLib.Variant("(as)", (seen,)))
    if member in ("Pause", "Play"):
        player["PlaybackStatus"] = "Playing" if member == "Play" else "Paused"
        seen.append(f"player: {member}")
        return answer.return_value(None)
    if member == "Typed":
        return answer.return_value(GLib.Variant("(s)", ("".join(typed),)))
    if member == "Close":
        seen.append(f"closed {path.rsplit('/', 1)[1]}")
        bound.pop(path, None)
        return answer.return_value(None)
    if member == "NotifyKeyboardKeysym" and alone:
        if args[3] == 1:
            typed.append(chr(args[2]))
        return answer.return_value(None)
    if member == "NotifyKeyboardKeysym":
        keys = GLib.Variant("(ub)", (args[2], args[3] == 1))
        bus.call_sync(
            MUTTER, keyboard(), f"{MUTTER}.Session", "NotifyKeyboardKeysym", keys, None, 0, -1
        )
        return answer.return_value(None)
    options = args[-1]
    if member == "CreateSession":
        results["session_handle"] = GLib.Variant("s", session(sender, options))
    elif member == "BindShortcuts":
        name, about = args[1][0]
        bound[args[0]] = (sender, name)
        seen.append(f"{apps[sender]} binds {name} to {about['preferred_trigger']}")
        results["shortcuts"] = trigger(name, about["preferred_trigger"])
    elif member == "SelectDevices":
        seen.append(f"typing, token {options.get('restore_token', 'none')}")
    elif member == "Start":
        if not alone:
            keyboard()
        tokens = sum(s.startswith("typing") for s in seen)
        results["restore_token"] = GLib.Variant("s", f"token-{tokens}")
    request = f"{PATH}/request/{sender[1:].replace('.', '_')}/{options['handle_token']}"
    answer.return_value(GLib.Variant("(o)", (request,)))
    response = GLib.Variant("(ua{sv})", (0, results))
    bus.emit_signal(sender, request, f"{PORTAL}.Request", "Response", response)


# GLib before 2.84 only has the old name.
register = getattr(bus, "register_object_with_closures2", bus.register_object)
for one in NODE.interfaces:
    if "mpris" in one.name:
        value = lambda *args: GLib.Variant("s", player[args[4]])  # noqa: E731
        register("/org/mpris/MediaPlayer2", one, on_call, value, None)
    elif one.name == NOTES:
        register(NOTES_PATH, one, on_call, None, None)
    elif one.name != f"{PORTAL}.Session":
        register(PATH, one, on_call, None, None)
Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2.test", 0, None, None)
if alone:
    Gio.bus_own_name_on_connection(bus, NOTES, 0, None, None)
Gio.bus_own_name_on_connection(
    bus, f"{PORTAL}.Desktop", 0, lambda *_: print("ready", flush=True), None
)
sys.exit(GLib.MainLoop().run())
