# Ghost’s GNOME Shell dictation helper

The session bus service `app.heyghost.Helper` exports a narrow dictation-only
interface at `/app/heyghost/Helper`:

- `Where() -> s`: JSON with pointer, caret, focused window geometry, `app_id`, `wm_class`,
  `window` (its id), `workspace`, `overview`, and text-input purpose/hints/sensitivity for the floating bubble
  and fallback focus checks.
- `BeginDictation() -> s`: starts a generation-bound, sender-scoped dictation lease and
  returns `{ generation, app_id, wm_class, window, has_text_input, sensitive, caret }`. Marks
  `sensitive = true` when Shell is locked/in overview, input purpose is `PASSWORD` or `PIN`,
  or `hidden-text` / `sensitive-data` hints are set (covering Mutter 50.1's unmapped `PIN`).
- `Around(generation: t) -> s`: for the same caller and under the same conditions as `CommitText`, the few letters next to the
  text cursor as the app tells GNOME: `["24 before", "8 after"]`, without what is selected, and both empty when the app doesn't say.
  `null` when something moved or the field is for passwords. Ghost needs them for the space and the capital.
- `CommitText(generation: t, text: s) -> b`: validates caller sender, unlocked/non-overview
  state, matching generation, unchanged window/input focus, and `sensitive == false`, then
  calls `Main.inputMethod.commit(text)` for instant native UTF-8 insertion.
- `IsCurrent() -> b`: false when the file on the disk is another one than GNOME has loaded, as after an update. Ghost's window then
  says that the new helper needs a new login.
- `CancelDictation(generation: t)`: invalidates the caller's active generation.

## Check without a running desktop

`blood/apps/linux/gnome-helper/check.sh` runs the real extension on a bus of its own, with stand-ins for the Shell. Needs `gjs`
and `glib-compile-resources`.

## Install

The package and the AppImage bring it. From a checkout, copy `ghost@heyghost.app` to `~/.local/share/gnome-shell/extensions/`.
Log out and in, then `gnome-extensions enable ghost@heyghost.app`. It works on GNOME 48 to 50.
