# pulse

The sound of this computer, for Blood: listen to a microphone, list the microphones there are, and mute a
speaker. Pure Blood, no C library. It speaks PulseAudio's protocol, which PipeWire answers to as well.

```blood
let s = pulse.Sound.open("My program")?
defer pulse.Sound.close(move s)
s.listen(pulse.Listen {})?                   // the microphone from the desktop's settings, 16 kHz, one channel
let frame: Vec<i16> = []
while s.hear(mut frame, 1_000_000_000)? { ... }   // 20 ms of sound at a time
s.stop()?
```

`apps/mic_try` is a complete program.

## What it promises

- The microphone is open only between `listen` and `stop`.
- It listens to the microphone you name or to none. PipeWire by itself would quietly pick another.
- One channel can be taken alone, for microphone arrays that put their cleaned sound beside a raw one.
- When nobody takes the sound, 30 seconds of it wait. After that, new sound is dropped.

## Limits

- Linux, with PipeWire or PulseAudio. Tried with PipeWire 1.0 and 1.6.
- It plays nothing yet, and changes no volumes.
- One microphone at a time per connection.

## Licence

MIT, like the rest of this repository.
