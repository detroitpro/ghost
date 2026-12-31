# overlay

A see-through window that floats above every other one, never takes the keyboard, and lets clicks through
to what is below. For bubbles, captions and other marks on the screen. Pure Blood: it speaks X11 over the
socket and needs no C library.

```blood
let o = overlay.Overlay.open(overlay.Options { title: "Captions", width: 220, height: 64 })?
defer overlay.Overlay.close(move o)
o.place(300, 300)?
o.draw(pixels)?          // 4 bytes for each pixel: blue, green, red, alpha
o.show()?
```

`apps/bubble` is a complete program.

## Limits

- Linux only, on X11 or on Wayland with XWayland. Tried on GNOME 50. Sway, KDE and plain X11 are not tried yet.
- You bring the pixels. It draws no text and no shapes.
- Colours are multiplied by alpha before you hand them over.
- On a screen scaled to more than 100% the desktop may enlarge the picture. Not tried yet.
- It can't find out where the text cursor or the mouse is. On GNOME, Ghost's Shell helper knows.

## Licence

MIT, like the rest of this repository.
