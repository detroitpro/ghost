**Ghost is written anew, in [Blood](https://github.com/anomalyco/blood).** It takes 0.3 GB of memory instead of 2.9 GB, and 47 MB on the disk with the speech model in it, instead of 2.5 GB. It needs no graphics card and no second download. Your key, dictionary, snippets and history come along.

**It needs GNOME 48 or newer, or KDE Plasma.** On Ubuntu 24.04 with its own GNOME 46, stay with 2026.12.12: this version can't get a key there yet.

**Not there yet:** the window. Until it is, settings are in `~/.config/ghost/taste.json` and past dictations in `blood-ghost history`. If you need those, stay with 2026.12.12 too.

**Gone on purpose:** Tidy, so that nothing you say ever goes to an AI service, and the tray icon.

**The package and the program are called `blood-ghost` now**, and not `heka-ghost-desktop`. The new one takes the old one's place.

`~/.cache/ghost/models` has the old speech model, 2.4 GB. This version doesn't need it.
