# tinyasr

Speech to text on the processor, in plain Blood, with Telegram's [TinyASR](https://github.com/dkaraush/tinyasr)
models. No C library, no graphics card, no internet.

```blood
let m = tinyasr.Model.load(file)?             // a .tzf file, unpacked
let spent = tinyasr.Spent {}
let text = m.read(sound, mut spent)           // 16 kHz, one channel, from -1 to 1
```

Get a model from TinyASR's `models` folder and unpack it with `gunzip`. `apps/read_try/test.sh` shows how, and
`apps/hear` is a complete program that listens to the microphone.

## How it does

Against the original library with its defaults, on public English recordings (FLEURS and LibriSpeech):

| Model | Recordings | Wrong words here | Wrong words there |
|---|---|---|---|
| `en-ru-uk` | 115 | 8.4% | 9.5% |
| `en-es-it-pt` | 140 | 9.2% | 9.6% |

On the news sentences alone the original is ahead by 0.2 to 0.4 points; on audiobooks this one is ahead. The original
also cuts recordings at pauses, which this doesn't do yet, so the two don't get exactly the same sound.

About 0.8 s for 10 s of speech on one core of an Intel Core i5-11600K that was busy with other work, and 0.3 GB of
memory.

## Limits

- One reading takes about 20 seconds of sound. Longer recordings have to be cut at pauses first, and that isn't here
  yet.
- Only the first language of a model: English in the two above.
- No live words yet, no list of words to favour, and not the "zapformer" models.
- Needs a processor with AVX2, as Blood does by default.

## Licence

Apache License 2.0, unlike the rest of this repository, because it is a port. See `LICENSE` and `NOTICE`.
