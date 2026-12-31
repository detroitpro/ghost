# dbus

D-Bus for Blood: call other programs on this computer, answer their calls, and hear their signals. Pure Blood,
no C library.

```blood
let b = dbus.Bus.session()?
defer dbus.Bus.close(move b)
let answer = b.call(dbus.Call { to: "org.freedesktop.portal.Desktop", path: "/org/freedesktop/portal/desktop",
    interface: "org.freedesktop.DBus.Properties", member: "Get",
    body: [dbus.text("org.freedesktop.portal.GlobalShortcuts"), dbus.text("version")] })?

b.listen("type='signal',interface='org.freedesktop.portal.GlobalShortcuts'")?
while b.next(1_000_000_000)? is .Some(m) { ... }      // waits a second at most
```

`apps/desk` is a complete program.

## What it promises

- Bytes from other programs are checked, never trusted: a wrong length, bad text or values nested too deep are
  refused.
- One message is 16 MB at most, and at most 1,024 wait to be read. Then the oldest go.
- A call without an answer stops after 25 seconds, or after the time you give `call_within`.

## Limits

- Linux, and the session bus or a bus whose socket path you know. No `unix:abstract` and no TCP addresses.
- No open files in messages. Such a message ends the connection.
- One task at a time per connection: `call` and `next` both wait.

## Licence

MIT, like the rest of this repository.
