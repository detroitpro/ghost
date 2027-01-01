# window

An ordinary window in pure Blood, over X11, without a C library and without a graphics driver. It hands over clicks, keys, the
mouse and pasted text, and takes a picture.

```blood
let w = window.Window.open(window.Options { title: "Hello", app: "my-app", width: 400, height: 300 })?
defer window.Window.close(move w)
loop {
    match w.next()? {
        .Draw => w.draw(pixels)?,        // blue, green, red and alpha for each pixel, multiplied by alpha
        .Stroke(.Letter(c)) => {},
        .Close => break,
        _ => {},
    }
}
```

- Letters come as the user's keyboard writes them: up to four layouts, Shift, AltGr, Caps Lock, and accents that wait for
  their letter.
- There is no frame around it, and its corners can be see-through. `drag` lets the user move it.
- `app` is the name of the `.desktop` file, so the desktop shows the right icon. A second window of the same `app` closes the first.

## Limits

- Linux, on X11 or on Wayland with XWayland. Tried on GNOME 50.
- One size. On a screen that is scaled up, the desktop enlarges the picture.
- It knows Latin and Cyrillic keys, and every key that the keyboard map gives as Unicode. No Chinese, Japanese or Korean input.
- A screen reader sees nothing in it.

## Licence

MIT, like the rest of this repository.
