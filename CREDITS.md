# Credits

`ding` bundles seven sounds, all sourced from [OpenGameArt](https://opengameart.org).
Each is credited below with its author and the licence the author released it under.

Every file has been converted to 16-bit 44.1 kHz WAV, peak-normalised to -3 dBFS so no
sound is jarringly louder than its neighbours, and trimmed of leading and trailing
silence so repeats run back-to-back rather than through dead air. `airfryer.wav` is
additionally an extract -- see the note below. No other alterations have been made.

| Sound | Author | Licence | Source |
|---|---|---|---|
| `airfryer` | bretbernhoft | CC0 1.0 | [General Household Sound Effects](https://opengameart.org/content/general-household-sound-effects) |
| `alert` | frosty ham | CC0 1.0 | [Alert/Notification Sound](https://opengameart.org/content/alertnotification-sound) |
| `bell` | rubberduck | CC0 1.0 | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) |
| `complete` | Brandon Morris | CC0 1.0 | [Completion sound.](https://opengameart.org/content/completion-sound) |
| `ding` | Wandering Door Games | CC-BY-SA 4.0 | [Dings](https://opengameart.org/content/dings-0) |
| `double` | Wandering Door Games | CC-BY-SA 4.0 | [Dings](https://opengameart.org/content/dings-0) |
| `glassbell` | Varkalandar | OGA-BY 3.0 | [Glass Bell Sounds](https://opengameart.org/content/glass-bell-sounds) |

## Obligations

Four of the seven are CC0 and carry no conditions.

**`ding` and `double`** are CC-BY-SA 4.0. Attribution to Wandering Door Games is given
above; the licence is at <https://creativecommons.org/licenses/by-sa/4.0/>. Share-alike
applies to these audio files and to derivatives of them -- it does not extend to the
code in this repository, which is a separate work under its own licence.

**`glassbell`** is offered by its author under OGA-BY 3.0, CC-BY 3.0 and CC-BY-SA 3.0.
It is used here under OGA-BY 3.0, with attribution to Varkalandar as given above.

## A note on `airfryer`

The upstream file is `airfryer01.wav`, a continuous two-minute recording of a complete
air-fryer cycle. The finish beep begins at 120.35s. `airfryer.wav` is that beep, cut at
120.35-122.10s, with 8ms fades applied to both edges to de-click the cut. The exact
offsets live in `tools/build-sounds.py` so the extract is reproducible.

For the curious: the same household pack contains `microwave01.wav` and `microwave02.wav`,
which sound like the obvious candidates for a tool such as this one. They are not --
both are recordings of a microwave *running*, and neither captures a completion beep.
A narrowband scan of their final seconds turns up nothing but 960 Hz magnetron hum.
