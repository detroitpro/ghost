"""The GLib side of test.sh: answers dbus_try, then calls it."""

import subprocess
import sys

from gi.repository import Gio, GLib

NAME = "dev.ghost.Peer"
NODE = Gio.DBusNodeInfo.new_for_xml(f"""<node><interface name="{NAME}">
<method name="Echo">
<arg type="a{{sv}}" direction="in"/><arg type="a{{sv}}" direction="out"/>
</method>
<method name="Fail"/><method name="Slow"/><method name="Ring"/>
<method name="Ready"><arg type="s" direction="in"/></method>
</interface></node>""")
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
loop = GLib.MainLoop()
results = []
held = []


def check(what, ok):
    print("ok  " if ok else "FAIL", what, flush=True)
    results.append(ok)


def call(to, member, body=None):
    return bus.call_sync(to, "/any", "dev.ghost.Try", member, body, None, 0, 5000, None)


def try_it(to):
    sent = GLib.Variant("(sa{sv}ad)", ("hé", {"k": GLib.Variant("(ib)", (4, True))}, [0.5, -2.0]))
    check("GLib gets back what it sent to Blood", call(to, "Echo", sent).equal(sent))
    try:
        call(to, "Nothing")
        check("an unknown call is refused", False)
    except GLib.Error as e:
        check("an unknown call is refused", "no Nothing here" in e.message)
    call(to, "Stop")
    return False


def on_call(_bus, _sender, _path, _interface, member, body, answer):
    if member == "Echo":
        answer.return_value(body)
    elif member == "Fail":
        answer.return_dbus_error("dev.ghost.No", "not today")
    elif member == "Slow":
        held.append(answer)  # Never answered.
    elif member == "Ring":
        bus.emit_signal(None, "/peer", NAME, "Rang", GLib.Variant("(i)", (-7,)))
        answer.return_value(None)
    elif member == "Ready":
        answer.return_value(None)
        GLib.idle_add(try_it, body.unpack()[0])


# GLib before 2.84 only has the old name.
register = getattr(bus, "register_object_with_closures2", bus.register_object)
register("/peer", NODE.interfaces[0], on_call, None, None)
Gio.bus_own_name_on_connection(bus, NAME, 0, None, None)
blood = Gio.Subprocess.new([sys.argv[1]], 0)
blood.wait_async(None, lambda *_: loop.quit())
GLib.timeout_add_seconds(40, lambda: subprocess.run(["kill", blood.get_identifier() or "0"]))
loop.run()
check("Blood's own checks passed", blood.get_exit_status() == 0)
sys.exit(0 if len(results) == 3 and all(results) else 1)
