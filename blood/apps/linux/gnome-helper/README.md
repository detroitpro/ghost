# Ghost’s GNOME Shell dictation helper

The session bus service `dev.heka.Ghost.Desktop` exports a narrow dictation-only
interface at `/dev/heka/Ghost/Desktop`:

- `Where() -> s`: JSON with pointer, caret, focused window geometry, `app_id`, `wm_class`,
  `window` (its id), `workspace`, `overview`, and text-input purpose/hints/sensitivity for the floating bubble
  and fallback focus checks.
- `BeginDictation() -> s`: starts a generation-bound, sender-scoped dictation lease and
  returns `{ generation, app_id, wm_class, window, has_text_input, sensitive, caret }`. Marks
  `sensitive = true` when Shell is locked/in overview, input purpose is `PASSWORD` or `PIN`,
  or `hidden-text` / `sensitive-data` hints are set (covering Mutter 50.1's unmapped `PIN`).
- `CommitText(generation: t, text: s) -> b`: validates caller sender, unlocked/non-overview
  state, matching generation, unchanged window/input focus, and `sensitive == false`, then
  calls `Main.inputMethod.commit(text)` for instant native UTF-8 insertion.
- `CancelDictation(generation: t)`: invalidates the caller's active generation.

## Check without a running desktop

`blood/apps/linux/gnome-helper/check.sh` runs the real extension on a bus of its own, with stand-ins for the Shell. Needs `gjs`
and `glib-compile-resources`.

## Install

The package and the AppImage bring it. From a checkout, copy `ghost-desktop@heka.dev` to `~/.local/share/gnome-shell/extensions/`.
Log out and in, then `gnome-extensions enable ghost-desktop@heka.dev`. It works on GNOME 48 to 50.
