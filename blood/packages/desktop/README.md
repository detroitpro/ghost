# desktop

What Ghost asks of a Linux desktop. It only does what it is told: when to write, and when not to, is decided in `ghost`.

| File | What it does |
|---|---|
| `focus.blood` | Finds the text field that has the keyboard, over the accessibility bus, and the few letters next to its cursor. Asks many things at once, so it takes about 10 ms |
| `helper.blood` | Talks to our helper in GNOME Shell, which writes any text at the cursor at once |
| `portal.blood` | The shortcut, Escape while dictating, and typing key by key where there is no helper |
| `keyring.blood` | Keeps the permission to type, so the desktop asks once |
| `desk.blood` | Puts them together as `ghost.Desk` |

## Good to know

- The letters next to the cursor come from the accessibility bus (GTK, Qt) or from GNOME's helper (web pages and apps made of them).
  Terminals say nothing, so there Ghost writes whole sentences without a space in front.
- Typing key by key takes plain English letters only. GNOME drops a letter without a key of its own and doesn't say so,
  so other text goes to the clipboard instead.
- A slow app may still be taking in typed letters after the last one was sent. If you go to another field in that
  moment, the rest lands there. Text from the helper arrives in one piece, so it can't happen there.
- Which window has the keyboard is known only with a helper that says so (since December 31, 2026). Without it, two windows of
  one app look the same.
