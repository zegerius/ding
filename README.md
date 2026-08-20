# ding

The oven's done. A little CLI that plays a kitchen-timer sound when a long job finishes.

```sh
make build && ding
pytest && ding double -m "tests green"
```

It returns immediately, so it never holds up your prompt or delays the next command
in a chain. Pass `--wait` if you want it to block.

## Install

```sh
git clone git@github.com:zegerius/ding.git ~/projects/ding
~/projects/ding/install.sh
```

That symlinks `bin/ding` into `~/.local/bin`. The sounds stay in the repo and `ding`
follows the symlink back to find them, so `git pull` picks up any new ones.

macOS only -- it plays through `afplay` and notifies through `osascript`.

## Sounds

```
$ ding --list
SOUND          LENGTH
airfryer        1.75s  (default)
alert           0.90s
bell            1.10s
complete        0.66s
ding            0.67s
double          1.18s
glassbell       2.42s
```

`airfryer` is a genuine appliance finish beep, cut out of a two-minute recording of a
full air-fryer cycle. `double` is the two-strike ding that sounds most like an oven.
All seven come from OpenGameArt -- see [CREDITS.md](CREDITS.md) for authors and licences.

### Changing the default

```sh
ding --set-default double     # remembered across shells
ding --unset-default          # back to airfryer
```

The choice is stored in `~/.config/ding/default`. For a single shell, `DING_SOUND`
takes precedence over it:

```sh
export DING_SOUND=bell
```

## Usage

```
ding [sound] [options]

  sound              Name from --list, or a path to an audio file.
  -l, --list         List the bundled sounds and exit.
  -w, --wait         Block until the sound finishes.
  -n, --repeat N     Play the sound N times.
  -g, --gap SECONDS  Silence between repeats (default 0.12).
  -v, --volume V     Playback volume, 0.0 to 2.0.
  -m, --message MSG  Also post a macOS notification banner.
  -d, --set-default S  Remember S as the default sound.
      --unset-default  Forget it.
  -h, --help         Show help.
```

### Repeats

`afplay` costs about 0.8s per invocation regardless of how short the file is, and it
never warms up -- so looping it ten times wastes eight seconds on process startup
alone. `ding` instead splices the repeats into a single WAV and plays that once, which
makes `-n 10` cost about as long as ten strikes actually take:

```sh
ding ding -n 10          # ~9s, of which 0.8s is overhead
ding bell -n 3 -g 0      # no gap at all, strikes run straight into each other
```

Repeats of a file you pass by path fall back to looping `afplay`, since splicing only
works on the plain 16-bit WAVs in `sounds/`.

Any audio file works, not just the bundled ones:

```sh
ding ~/Music/gong.aiff
```

## A note on Bluetooth

If your output is AirPods or another Bluetooth device, expect the sound to land
roughly 1.5-2s after you run `ding`. That is the Bluetooth link waking up -- the same
delay applies to a 0.05s file, and there is nothing the tool can do about it. Wired or
built-in output is immediate.

Because an idle link also swallows the first fraction of a second while it ramps up,
`ding` puts 0.30s of silence in front of the first strike so the attack survives. The
sounds themselves are stored trimmed; the lead-in is added at playback time, which is
why it does not repeat before every strike in `-n`. Adjust `LEAD_IN` at the top of
`bin/ding` if you are on wired output and want those milliseconds back.

## Development

```sh
./test.sh                    # 35 tests, runs silently at volume 0
python3 tools/build-sounds.py  # re-download and rebuild sounds/ from source
```

`build-sounds.py` is the record of where every sound came from and what was done to it.
If you change the set, update [CREDITS.md](CREDITS.md) to match.

## Licence

Code is MIT ([LICENSE](LICENSE)). The audio is third-party and under its own terms,
which include two CC-BY-SA files and one OGA-BY file -- see [CREDITS.md](CREDITS.md).
