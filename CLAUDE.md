# Ghost: how to work on it

Ghost turns speech into text at the cursor, in any app on Linux: hold a key, talk, let go. It is written in
[Blood](https://github.com/anomalyco/blood) and lives in `blood/`. **Read [blood/README.md](blood/README.md) first**: what is where, how to
build and test, and the rules for the code.

## What must stay true

1. **What is said stays on this computer, and sound is never saved.** Dictated words never end up in a log, a notification or an
   error message. They are `Redacted` in the code, so they can't by accident. What does go out is one question a day to GitHub about a new
   version, by way of `curl`, with nothing about the user in it.
2. **Password and PIN fields are refused.** Nothing is typed, copied or kept there.
3. **History is text, for this user alone, and only for as long as they want.** With `"history_days": 0` no word touches the disk.
4. **Permissions and keys are in the desktop's keyring**, never in a file or a log.
5. **Nothing of the user's is lost** by an update, and nothing gets deleted without them saying so.
6. **Only signed files get installed**, and root checks for itself.

A test guards each of these. If you change one, change its test on purpose and say so.

## What is where

| Folder | What it is |
|---|---|
| `blood/` | Ghost |
| `blood/apps/linux/gnome-helper/` | the helper inside GNOME Shell. The one thing in JavaScript, because GNOME runs nothing else |
| `docs/` | [numbers](docs/numbers.md) for the website, [releases](docs/releasing.md), the [guide for agents that install Ghost](docs/agent-setup.md) |
| `site/` | the website, one page in plain HTML: [docs/site.md](docs/site.md) |
| `tools/`, `scripts/`, `infra/` | versions and releases |

## Before you push

```sh
make check      # what needs no desktop: a minute or two
make try-gnome  # after changing how Ghost talks to the desktop: dictates in a GNOME nobody sees
```

- `main` takes only pull requests that pass CI. A merge to `main` is released the next night.
- Numbers on the website and in the README come from `docs/numbers.md`. Measure again after anything that could change one.
- A newer Blood gets a row in the README, measured before and after: [how](docs/numbers.md#a-newer-blood).
- Before someone tries something on their own computer, look at that desktop's settings. A key that is in use elsewhere never reaches Ghost.
- Never run a blanket `git clean`.
