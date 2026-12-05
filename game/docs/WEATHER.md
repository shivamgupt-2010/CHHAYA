# CHHAYA — weather & time of day, scene by scene

One rule governs all of it:

> **The weather is the emotional barometer.** It starts warm, clear and ordinary, and
> it degrades as Aarav does. The final shot reuses the exact light of the first shot,
> because that is how the player feels the loop close.

Nothing here is a dynamic day/night cycle. Every scene is authored at one fixed time
with one sun angle, one sky and one set of lights. Dynamic time costs frames and
destroys composition; the player should never see the sun move.

---

## 1. Prologue — Pune, before anything

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| P1 | Home, Pune — packing; grandfather's seal | 06:40 | Clear, humid, rain dried overnight | Low gold sun through a window, mosquito-coil haze |
| P2 | Street, auto, traffic, street food | 09:30 | Clear, dust in the air | Hard sun, short shadows, blown highlights |
| P3 | Hotel room, Pune | 15:10 | Bright, thin high cloud | Curtains glowing, room in bounce light |
| P4 | Shaniwar Wada — queue and gate | 17:20 | Clear, high cirrus, **wet from an earlier shower** | Golden hour, sun 8° up, west, wet stone |

P4 is the reference image: *Main Gate, golden hour, wet steps, dark weathered basalt.*
The whole first impression of the game lives in this frame.

## 2. Chapter I — Shaniwar Wada (Memory)

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| C1-1 | Gate approach, crowds, guides | 17:20 | Clear, wet stone | Golden hour, long shadows across the steps |
| C1-2 | Main courtyard | 18:10 | Clear, sun off the walls | Dusk; lamps lit; wet paving reflecting flame |
| C1-3 | Diwan-e-Aam | 18:30 | — (interior) | Deep shade, dust shafts through the west arcade |
| C1-4 | North court | 19:00 | Clear, first cold | Blue hour, no firelight, sky the only source |
| C1-5 | Wing interior / bastion stair | 19:15 | — | Moon through jali, hard slats of light |
| C1-6 | Underground passage | night | Dripping, no sky | Torch only. Warm → neutral → cold as he descends |
| C1-7 | Inscription chamber | — | — | One shaft, everything else black |
| C1-8 | Blackout | — | — | Cut to black |

The corridor sequence is the GDD's "warm → neutral → cold" line, made literal.

## 3. Interlude — the hotel, reality breaking

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| H1 | Hotel room, waking | 08:10 | Bright, thin cloud | Daylight through curtains, ordinary, wrong |
| H2 | Lobby and corridor | 09:00 | — | Mixed fluorescent + daylight, greenish |
| H3 | Street to the Archivist | 11:00 | Clear, hot, humid | Hard overhead sun, no softness |

## 4. Chapter II — Vijayraghavgarh (Presence)

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| C2-1 | Hill approach and fort view | 17:40 | Broken cloud, wind | Low sun raking the ridge (reference image: Fort View) |
| C2-2 | Gate, ramparts, first terrace | 18:30 | Cloud thickening | Last warm light, then nothing |
| C2-3 | Interior, first night | 21:00 | Clear, low full moon | Cold moon key, no shadow softening |
| C2-4 | Torch exploration | 22:00 | Valley mist rising | Moon dims behind cloud; torches become the only light |
| C2-5 | The Pursuit | 23:30 | Fog, drizzle starting | No moon. Torch pools, wet stone, breath |
| C2-6 | Escape, pre-dawn | 05:10 | Ground mist, clearing | Blue hour, sun not yet up |

Vijayraghavgarh is the only chapter with a weather *turn* inside it: clear → mist →
fog. That is the chapter's whole dramatic shape, told without a word.

## 5. Chapter III — Kuldhara (Absence)

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| C3-1 | Desert road | 12:40 | White sky, heat shimmer, dust | Overhead sun, no shadows, everything bleached |
| C3-2 | Village edge | 15:30 | Clear, dust haze | Hard sun, long shadows, deep silence |
| C3-3 | Empty streets and houses | 16:30 | Dust in the air | Warm gold, heavy contrast |
| C3-4 | House interiors | 17:00 | — | Shafts through broken roofs, dust motes |
| C3-5 | The village at night | 21:30 | Clear, no wind, low moon rising | Low moon on the horizon, one lamp burning in an empty house |
| C3-6 | Dawn, the ninth name | 05:40 | Cold mist in the low ground | Flat blue, no warmth at all |

Kuldhara is the only chapter that is *bright* while being the loneliest. Absence in
full sun is more frightening than absence in the dark, and it stops the game from
being four chapters of night.

## 6. Chapter IV — Rakhgarh (Truth)

| # | Scene | Time | Weather | Light |
|---|---|---|---|---|
| C4-1 | Approach | 14:00 | Overcast, drizzle | Flat grey, **no shadows anywhere** — the first scene in the game without a sun |
| C4-2 | Entry hall | — | — | Cold practicals, no daylight |
| C4-3 | The archive | — | — | One hanging lamp, hundreds of names in the dark |
| C4-4 | The recording | — | — | Phone screen as the key light on his face |
| C4-5 | The collapse run | — | every place at its signature light | Wada dusk, Vijay night, Kuldhara noon, hotel morning — strobing |
| C4-6 | The choice, the seal burning | — | — | Black, one point of fire, nothing else |
| C4-7 | Morning, Pune, six months earlier | 07:20 | Clear, ordinary | The most boring, most beautiful light in the game |
| C4-8 | Final shot, Shaniwar Wada | 17:20 | Clear, wet from an earlier shower | **Identical to C1-1.** He is outside the gate now. |

C4-1 is the only overcast daylight scene in the game. Players will not be able to
say why it feels wrong; the reason is that every other daylight scene had a sun and
this one doesn't.

---

## 7. The technical model

One script owns all of it: `scripts/Weather.gd`, a resource of named presets. A
scene asks for `"wada_golden"` and gets:

- `sun_angle` (deg), `sun_colour`, `sun_energy`
- `moon_energy`
- `sky_top`, `sky_horizon`, `sky_ground`, `cloud_amount`, `cloud_colour`
- `ambient_colour`, `ambient_energy`
- `fog_colour`, `fog_density`, `fog_height`
- `wetness` 0–1, `dust` 0–1, `mist` 0–1, `wind` 0–1
- `exposure`, `contrast`, `saturation`

Twelve presets cover the whole game:

| Preset | Used by |
|---|---|
| `pune_morning` | P1, C4-7 |
| `pune_hard_noon` | P2, H3, C3-1 |
| `hotel_afternoon` | P3, H1 |
| `wada_golden` | P4, C1-1, C4-8 |
| `wada_dusk` | C1-2, C1-3 |
| `wada_night` | C1-4, C1-5 |
| `vijay_sunset` | C2-1, C2-2 |
| `vijay_moon` | C2-3, C2-4 |
| `vijay_fog` | C2-5, C2-6 |
| `kuldhara_noon` | C3-1 … C3-4 |
| `kuldhara_night` | C3-5 |
| `rakhgarh_overcast` | C4-1 … C4-6 |

## 8. What the reference images actually teach

Stripping the render quality out, the montage is five repeatable tricks:

1. **Wet ground.** Every strong image has a wet or polished floor carrying light.
   A dry stone floor reads as a game; a wet one reads as a photograph.
2. **One dominant source, everything else falloff.** The gate is all low sun; the
   courtyard is all lamps; the passage is all torch. Never a flat ambient fill.
3. **Sky with structure.** Clouds, not gradients. The sky is two-thirds of the
   perceived realism in an exterior.
4. **Deep blacks with one warm thing inside them.** The Kuldhara night frame works
   because there is exactly one lamp.
5. **Dust in the beam.** Volumetric shafts and motes are what sell "air" in an
   interior.

## 9. What this hardware can and cannot do

Honest comparison with that montage:

| Reference | On a Mali-G57 at 30 fps | Plan |
|---|---|---|
| Photoreal wet basalt | Not at that resolution | Procedural stone + wetness ramp + low roughness + fake reflection of flame |
| Full volumetric god rays | No | Additive shaft quads, already in `_shafts()`, driven by the sun |
| Real cloud sky | No HDRI pipeline | Procedural cloud texture on the sky + gradient |
| Dust motes, rain, mist | Yes, cheaply | GPUParticles3D, 64–128 particles near camera |
| Screen-space reflections | Only if the mobile renderer allows it | Fall back to a baked reflection probe at floor level |
| Film-grade grade | Yes | Post-process: exposure, contrast, S-curve, split-tone |

The montage is concept art at film quality. We will not match its pixel detail on a
phone. We can match its **lighting logic, composition and material story**, and the
60–70 minute film — rendered in-engine at desktop settings — is where the look gets
closest to those images.

## 10. What to change in the build next

The current golden-hour target is wrong in three ways, all fixable:

1. The sun is at **38° elevation** (`rotation_degrees = Vector3(-52, -62, 0)`). Golden
   hour is **8–10°**. In Godot a DirectionalLight3D points down its local **-Z**, so
   `rotation.x = -90` is the sun straight overhead and the elevation is `-rotation.x`:
   8–10° is `rotation.x ≈ -9`. That single number is the difference between
   "afternoon" and the reference gate.
2. The stone is dry. Add a `wetness` parameter that darkens albedo ~35%, drops
   roughness to ~0.25 and adds a puddle mask to the floor material.
3. Ambient is too high and too blue, which flattens the walls. Halve it and let the
   low sun rake across the crenellations.

Order of work: build `wada_golden` first, because it is the first frame of the game
and the strongest single image in the reference.
