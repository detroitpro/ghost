# Numbers

What Ghost costs and how good it is, for the website and for everyone who wants to check. **The website shows these first**, and
takes every number from here. A number without a way to measure it again doesn't belong here.

These are for the Blood version (`blood/`), which will replace the Rust one. Measured on December 31, 2026, on an Intel Core
i5-11600K from 2021, without using a graphics card.

## For the top of the page

| Say | Exactly | Against the Rust version |
|---|---|---|
| **0.3 GB of memory** | 295 MB, at most 313 MB; 325 MB after an afternoon of real use | 2.9 GB (2.6 GB for `ghostd`, 0.33 GB for the desktop app): **9 times less** |
| **47 MB, everything included** | program 6.9 MB, speech model 38.3 MB, voice detector 2.2 MB. It was 48 MB with Blood 0.0.28, whose program was 7.5 MB | 2.5 GB (72 MB installed, 2.4 GB for the speech model): **50 times less** |
| **One download of 39 MB, and it works** | 38.7 MB for Debian and Ubuntu, 39.4 MB as an AppImage; the package has the speech model in it and needs only the C library (glibc 2.38: Ubuntu 24.04 and 26.04, Debian 13) | 82 MB, then 2.4 GB for the speech model |
| **Nothing runs until you press the key** | 0.0% of one core: 1.5 milliseconds of processor time in 45 seconds, microphone closed | not measured |
| **Your voice never leaves your computer** | the program connects to no other computer. Once a day, and when its window opens, it has `curl` ask GitHub for the number of the newest version, with nothing about you in the question, and you can turn that off. The speech model couldn't connect even if it wanted to: its package has no network access (`caps`). The microphone's package does, because a socket on this computer counts as one | the same promise |
| **Ready in a second** | 0.9 to 1.0 s from starting the program to the key working, model loaded | not measured |

## The rest

| | Blood version | Rust version |
|---|---|---|
| Asking for the microphone to the first sound | 0.05 to 0.09 s | 0.20 s for half of them, counted from the key press |
| Letting go of the key to the words in the field | 0.09 s for half of them after a short pause, 0.20 s right at the last word, 0.26 s at worst. The same sentence of 4 s each time | 0.46 s for half of them, 1.2 s for nine in ten, in 251 real dictations |
| Starting to talk to the first word in the bubble | about 0.9 s for half of them, 1.3 s for nine in ten, in 22 recordings in English | not measured |
| Processor time for a dictation of 4.3 s | 0.9 s. It was 2.2 s before the live mode, when Ghost read everything again and again to show the words | not measured |
| Reading 10 s of speech | about 0.8 s on one busy core | not measured |
| Finding the text field with the keyboard | about 0.01 s | not measured |
| Programs that run | 1 | 2 |
| Memory for the window with the settings | 13 to 15 MB, only while it is open | 0.33 GB for the desktop app, which always ran |
| Lines of code, tests included | 13,000 | 64,900 (51,180 of Rust, 11,555 of TypeScript, 2,156 of CSS), for more features |

## How many words are wrong

Public recordings of people reading aloud. Names, numbers and spelling count as in the usual tests of speech models.

| Recordings | TinyASR in Ghost | Others |
|---|---|---|
| 140 in English, 2,595 words | **7.9%** | |
| 70 of those, from audiobooks | 6.2% | |
| 56 of those, from the news | 8.0% | 6.2% with Parakeet, compressed to 8 bits |
| 115 in English | 8.4% | 9.5% with TinyASR's own program |

A second model, for English, Spanish, Italian and Portuguese, has 9.2% wrong in English.

The other languages, in a small test: 12 recordings from the news each, 200 to 360 words, so a few points up or down are luck.

| | | | | |
|---|---|---|---|---|
| Spanish 3.4% | Russian 4.5% | German 4.8% | Polish 5.6% | Slovak 5.8% |
| Indonesian 5.9% | Ukrainian 6.1% | Italian 6.3% | Portuguese 7.0% | Azerbaijani 7.3% |
| Czech 7.6% | Turkish 9.4% | French 9.8% | Malay 11.2% | English 6.4% |

**The live mode by itself** gets more words wrong than reading whole, which is why Ghost never types what it hears. In the same test, 10
recordings each, read whole and live: English 6.2% and 10.0%, German 3.3% and 8.6%, French 9.6% and 16.4%, Spanish 3.8% and 4.7%,
Russian 4.1% and 6.2%. In the other ten languages it is 1 to 4 points behind, and in Turkish 1 ahead, which is luck.

## Don't say yet

- **How many times faster than the Rust version it is.** Its 0.46 s are from 251 real dictations of any length, and the numbers here
  are from one sentence, over and over.
- **That it is as accurate as Parakeet.** It isn't: about 8 words in 100 are wrong against 6. The Rust version uses the full-size
  Parakeet, which wasn't tested on these recordings.
- **Anything about other apps.** Nobody measured it.
- **"Live words are as good as the typed ones."** They aren't, and they change: see above.
- **"Ghost never uses the internet."** It looks for new versions. What never leaves is your voice and your words.
- **"50 times less"** counts the speech model. The program alone is 11 times smaller.

## Measure again

Before the website goes up, and after anything that could change a number:

```sh
blood/apps/linux/gnome/test.sh measure     # memory, processor, start, key to text. About a minute, on a quiet computer
blood/apps/linux/gnome/test.sh window      # what the window needs
blood run mic_try.main -- listen 2         # the first sound of your own microphone
ls -l ~/.cache/ghost/blood                 # the models
blood/apps/linux/package.sh 0.0.1 /tmp/p   # the size of the download
```

The accuracy test uses LibriSpeech and FLEURS recordings and the `jiwer` and `whisper-normalizer` packages. It isn't in this
repository yet.

## A newer Blood

The README has a row for each time Ghost moved to a newer Blood. Whoever moves it adds the next one, on top, in the same pull request.

1. **The same Ghost, twice.** `gh workflow run release.yml --ref BRANCH` makes the package as people get it and publishes nothing. Run it
   for `main` and for the branch that changes only Blood. A program built at home has another size.
2. **Both at the same time**, on a quiet computer, so that both meet the same conditions:

   ```sh
   dpkg-deb -x old.deb /tmp/old; dpkg-deb -x new.deb /tmp/new
   for v in old new; do GHOST=/tmp/$v/usr/bin/blood-ghost blood/apps/linux/gnome/test.sh measure >/tmp/$v.txt & done; wait
   ```

3. **Write down what got worse, too.** If "47 MB" or another number above changed, correct it everywhere: `git grep` finds them.
