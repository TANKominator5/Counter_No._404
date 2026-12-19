# Audio requests

The first audio delivery contains three original synthesized effects, all
integrated as Ogg Vorbis. The supplier permits use, modification,
redistribution, and shipment without attribution. No external recordings
or samples were used. The source delivery note remains in `Made_Assets/`.

## Spatial effects

The additional recordings in `assets/audio/foley/` are from OpenGameArt.
All five packs are dedicated to the public domain under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). They are
bundled with the game and require no network connection.

| Source | Recordings used |
| --- | --- |
| [Footsteps](https://opengameart.org/content/footsteps-0) — GboxMikeFozzy | 01–06, for player and visitor footsteps |
| [Various Paper Sound Effects](https://opengameart.org/content/various-paper-sound-effects) — Luckius | Paper sounds 1–3, for folder actions, counter handovers and printer feeds |
| [Pencil Sounds](https://opengameart.org/content/pencil-sounds) — AntumDeluge, from [NachtmahrTV](https://freesound.org/s/571800/) | `pencil_write.flac`, for the four officers writing |
| [Mechanical Sounds](https://opengameart.org/content/mechanical-sounds) — Brian MacIntosh (BMacZero) | `lightclunk1/2.wav` and `mechanical1/2.wav`, for copier and ID printer mechanisms |
| [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) — rubberduck | `machine_01.ogg` and `machine_03.ogg`, for copier and ID printer motors |

These are mono 44.1 kHz Vorbis edits with low-frequency rumble filtered,
short fades and level adjustments. The two machine cycles layer motor,
mechanism and paper recordings at different speeds. The Office bus adds
light room reflections to the spatial effects and the existing approval
stamp. The two original background tones stay on Master.

## Approval stamp

Request ID: AUDIO-STAMP-001

Name: Approval stamp

Status: Integrated

Playback: A positional one-shot at the senior officer's desk when the
certificate is approved.

Purpose: One-shot for the stamp when the senior administrative officer
issues the Certificate of Administrative Eligibility.

Description: A clean, isolated, mechanical impact of one self-inking desk
stamp pressed once onto a single sheet of paper. Close and dry, with a short
paper resonance and no room tone. One hit only. No voices, no music, no
second tap, and no handling noise before or after the impact.

Duration: About 0.5 seconds, with no more than 10 milliseconds of silence at
the start and a short fade on the tail.

Format: Ogg Vorbis, mono, 44100 Hz or 48000 Hz, peak near -1 dBFS, no
clipping.

Destination: assets/audio/approval_stamp.ogg

License: An original recording, or a license that allows this project to
ship the file. Record the credit in the delivery note when the license asks
for one.

## Optional ambience

The office room tone runs as a quiet bed. The corridor loop is a positional
emitter that fades with distance. Both loop through Godot's import settings.

Request ID: AUDIO-AMBIENCE-OFFICE-001

Name: Office room tone

Status: Integrated

Purpose: A quiet bed under the staff rooms, if a later atmosphere pass wants
one.

Description: A seamless loop of a still office: a slow ceiling fan, a faint
electrical hum, and rare paper movement. No speech, no radio, no music, and
no identifiable language.

Duration: 20 to 40 seconds, loopable without a click.

Format: Ogg Vorbis, stereo, 44100 Hz or 48000 Hz, kept quiet.

Destination: assets/audio/office_room_tone.ogg

License: An original recording, or a license that allows this project to
ship the file, with any required credit in the delivery note.

Request ID: AUDIO-AMBIENCE-CORRIDOR-001

Name: Corridor room tone

Status: Integrated

Purpose: A second optional bed for the north–south corridor and the waiting
room.

Description: A seamless loop, a little more open than the office tone:
distant fan, soft air, and a rare muffled footstep. No voices, no
announcements, no music, and no identifiable language.

Duration: 20 to 40 seconds, loopable without a click.

Format: Ogg Vorbis, stereo, 44100 Hz or 48000 Hz, kept quiet.

Destination: assets/audio/corridor_room_tone.ogg

License: An original recording, or a license that allows this project to
ship the file, with any required credit in the delivery note.
