# clipboard

Puts text on the clipboard. Pure Blood, over X11, and GNOME and KDE pass it on to Wayland programs.

```blood
let c = clipboard.Clipboard.hold(std.Redacted.new("hello"))?
defer clipboard.Clipboard.close(move c)
c.serve()?          // hands it out until someone else copies something
```

On X11 a clipboard isn't a place: the program that copied keeps the text and hands it out. So give `serve` a task of its own.

## Limits

- Linux, on X11 or on Wayland with XWayland. Tried on GNOME 50.
- Text only, 200,000 bytes at most. It doesn't read the clipboard.

## Licence

MIT, like the rest of this repository.
