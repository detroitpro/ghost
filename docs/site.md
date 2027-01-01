# The website: heyghost.app

One page in plain HTML and CSS, in `site/`. No build, no scripts, no cookies, and nothing from anywhere else. Open
`site/index.html` in a browser and that's it.

- **The numbers come first**, memory above all. They come from [numbers.md](numbers.md), which says how each was measured and what not to
  claim. Change one there and here.
- **It says where the old version was better.** That stays, for as long as it's true.
- **The look is the launch film's:** black, one red, tall letters that glow and drip. `style.css` has all of it. The letters are Libre
  Caslon Condensed, JetBrains Mono and Inter (all SIL Open Font License), cut down to what the page needs with `pyftsubset`.
- **Words that come live**, in the dictation in the middle and under "Dead. But live.", are CSS too: each has the second it comes
  (`--t`) and the one it turns white (`--w`), and one number that counts up (`--now`) does the rest.
- **The dictation in the middle** is drawn in CSS and goes round every 9 seconds. The bubble shows what Ghost really writes: its
  speech model leaves out the "um" by itself, so the "um" hangs around outside. Whoever asks their computer for less motion gets a still.
- **The film** is `media/ghost.mp4` (720p) with captions in `media/ghost.vtt`. It was made with
  [Bloodshot](https://github.com/anomalyco/bloodshot), which is written in Blood too.
- `/agents.md` is [agent-setup.md](agent-setup.md), copied when the page goes online.

`uv run pytest tools/tests/test_site.py` checks that every file, place and link is there, that nothing comes from elsewhere, that the
first look stays small, and that the big numbers are the measured ones. CI runs it.

`scripts/site-online.sh` puts it online, on Cloudflare Pages. Nothing does that by itself, so run it after a merge that touches `site/` or
`docs/agent-setup.md`. `PREVIEW=1` shows a version at an address of its own first.
