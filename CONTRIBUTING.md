# Contributing to Ghost

## Something is wrong

Open an [issue](https://github.com/detroitpro/ghost/issues) and say what you did, what you expected and what happened. It helps to know:

- the distribution, the desktop and its version, and Wayland or X11
- `blood-ghost version`
- the log: start Ghost in a terminal, or `journalctl --user -e | grep -i ghost`. It never has your words in it, but read it before you
  post it
- `blood-ghost history` finds the words? Then they were heard and couldn't be written

Ghost never reports anything by itself.

## Change something

1. Read [CLAUDE.md](CLAUDE.md): what must stay true. [blood/README.md](blood/README.md) has the rules for the code and every test.
2. Start a fix with a test that fails.
3. `make check`, and `make try-gnome` if it is about the desktop.
4. Open a pull request. It says what changes for people, how you know that it works, and what could go wrong.

By sending a change you agree that it is under the [MIT licence](LICENSE).
