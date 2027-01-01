# tinyasr

Speech to text on the processor, in plain Blood, with Telegram's [TinyASR](https://github.com/dkaraush/tinyasr)
models. No C library, no graphics card, no internet.

```blood
let m = tinyasr.Model.load(file, "en")?       // a .tzf file, unpacked, and one of its languages
let spent = tinyasr.Spent {}
let text = m.read(sound, mut spent).words     // 16 kHz, one channel, from -1 to 1
```

A dictation of any length is read while it goes on:

```blood
let v = tinyasr.Vad.load(voice)?              // silero_vad.onnx: is anyone speaking?
let d = tinyasr.Dictation.new()
d.add(v, twenty_ms_of_sound)                  // again and again
let _ = d.read_ready(m)                       // reads a stretch when there is a pause, after 8 to 20 s
let text = d.finish(m)                        // only the last stretch is left
```

To show words while someone still talks there is the live mode. It hears every bit of sound once, a third of a second at a time, and
never goes back. So read the open stretch whole in each pause, and show only the words after it from the live mode, at best each in a
task of its own:

```blood
let s = tinyasr.Stream.new(m)
let _ = s.add(m, twenty_ms_of_sound)          // true when it has heard another bit
if d.glimpse() is .Some(g) { d.glimpsed(g.stretch, g.end, g.read(m)) }   // in a pause
let whole = d.so_far()
show(whole, tinyasr.newest(tinyasr.timed_words(m.pieces, s.heard()), whole, d.last_word()))
```

The model takes everything for a whole sentence, so the first word gets a capital. When it goes into the middle of one, ask:

```blood
if d.opening is .Some(o) && m.is_small(o, "I think that") {   // after `finish`. Names and German nouns aren't
    // give it a small letter
}
```

Both files are in TinyASR's `models` folder. Unpack them with `gunzip`. `apps/read_try/test.sh` shows how, and
`apps/hear` is a complete program that listens to the microphone.

## How it does

Against the original library with its defaults, on public English recordings (FLEURS and LibriSpeech):

| Model | Recordings | Wrong words here | Wrong words there |
|---|---|---|---|
| `en-ru-uk` | 115 | 8.4% | 9.5% |
| `en-es-it-pt` | 140 | 9.2% | 9.6% |

On the news sentences alone the original is ahead by 0.2 to 0.4 points; on audiobooks this one is ahead. The original
also cuts recordings at pauses, which this doesn't do yet, so the two don't get exactly the same sound.

Seven recordings of about a minute, read along as a dictation: 6.4% wrong words, against 6.2% when cut by hand.
At the end at most 0.8 s of work was left.

About 0.8 s for 10 s of speech on one core of an Intel Core i5-11600K that was busy with other work, and 0.3 GB of
memory.

## Limits

- `read` takes about 20 seconds of sound at most. Use `Dictation` for more.
- `read_ready` can take a second, so the microphone has to wait or be read elsewhere meanwhile.
- One language at a time, as in the original. `Model.load` has to be told which.
- The live mode gets more words wrong than `read`: in English about 10 in 100 against 6. It is for showing, not for keeping.
- No list of words to favour, and not the "zapformer" models: those are 26 of the 38 files. What works is
  `ar`, `en-es-it-pt`, `en-fa`, `en-km`, `en-ru-uk`, `fr-de`, `hi-mr-ur`, `id-ms`, `pl-cs-sk`, `tr-az`, `uz` and `zh`. Languages without
  spaces between words, and those with other marks than . ? ! at the end of a sentence, weren't tried.
- Needs a processor with AVX2, as Blood does by default.

## Licence

Apache License 2.0, unlike the rest of this repository, because it is a port. See `LICENSE` and `NOTICE`.
