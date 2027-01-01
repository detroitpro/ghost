# look

What Ghost looks like, as pixels: a small pill that grows into a card when there are words or a message, letters, and Ghost
itself. Pure: it draws into memory, and `overlay` or `window` puts that on the screen. One frame of the bubble takes about 1 ms
with three lines of text.

- `look.blood`: the card, its glow, the voice bars and dots.
- `ghost.blood`: Ghost at any size, with eyes that look somewhere.
- `letters.blood`: fills the outlines that Blood's `text.font` reads from the font. No kerning yet.
- `inter.blood`: the font, inside the program. `font/make.sh` makes it from Inter Medium: Latin and Cyrillic, 30 KB.
- `caslon.blood`: the font of the headlines, capitals and digits of Libre Caslon Condensed, 5 KB.

`blood run bubble.main -- 300 300 5 0 clear "Some words"` shows it.

## Licence

MIT, like the rest of this repository. The fonts are [Inter](https://github.com/rsms/inter) and
[Libre Caslon Condensed](https://github.com/ertekinno/libre-caslon-condensed), under the SIL Open Font License in `font/`.
