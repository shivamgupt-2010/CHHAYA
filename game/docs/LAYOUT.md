> **Historical planning note.** This was the Day 2 bazaar-street layout and is
> superseded. The build now follows Shaniwar Wada's real arrangement; see
> `docs/STATE.md` for the current plan and asset state.

# CHHAYA — Shaniwar Wada layout plan (Day 2 target)

Coordinates are metres, +X east, −Z deeper into the fort. The player spawns at
`z = +21` facing −Z. Everything below is measured against the current build so the
new zones bolt on without moving what already works.

## Current build (the mock)

| Element | Position | Size |
|---|---|---|
| Courtyard floor | (0, 14) | 46 × 36 |
| East / west walls | x = ±25 | 1.2 thick, 6 high |
| South wall (behind spawn) | z = 38 | 50 wide |
| Gatehouse | around z = +34 | arch opening ~7 wide |
| Diwan-e-Aam hall | (0, −14) | 36 × 22, plinth 1.2 high |
| Arcade wings | x = ±16.7 | 4 bays each, z +6 … −11 |
| Ground plane | (0, 10) | 130 × 130 |

Playable area today: roughly **50 × 58 m**. Walking gate → hall at 2.3 m/s takes
about 20 seconds. That is too small for a chapter that has to carry an hour.

## Target build

| Zone | Extent | Purpose |
|---|---|---|
| **A. Bazaar street** | x −22…22, z 38…92 | arrival, crowd, the first wrongness; the approach must be *long* |
| **B. Main courtyard** | existing 46 × 36 | the familiar space; unchanged |
| **C. Diwan-e-Aam + inner chamber** | existing hall, add z −25…−34 | where the first audience scene happens |
| **D. North court** | x −25…25, z −34…−68 | palace quarter: kitchens, stores, women's court |
| **E. East wing interior** | x 25…33, z −20…30 | rooms you can enter, not a facade |
| **F. West wing interior** | x −33…−25, z −20…30 | mirror of E, different contents |
| **G. Four bastions** | at the corners of B | interiors, stairs to the rampart, one is a dead end |
| **H. Well shaft + channels** | below B, y −6…0 | the underground stub, entrance in the north court |

Total playable footprint: **≈ 66 × 160 m**, a little over 10,000 m². Gate to the
far end of the north court is a 75 m walk, ~35 seconds at walking pace — long
enough that the player crosses the whole map only when the game wants them to.

## Distances that matter for pacing

| Walk | Distance | Time at 2.3 m/s |
|---|---|---|
| Street entrance → gate | 45 m | 20 s |
| Gate → hall steps | 48 m | 21 s |
| Hall → north court | 30 m | 13 s |
| Courtyard circuit (one lap) | 130 m | 56 s |

A chapter that asks the player to cross the courtyard six times, with a detour
into each wing and one trip down the well, is about 18–22 minutes of pure walking
before any interaction. That is the density we need to hit 8–12 hours across four
chapters without padding.

## Build order for Day 2

1. Old city wall and street front (zone A) — the first thing the player sees.
2. Close the north side of the courtyard and open the passage into D.
3. Shells for E, F and the four bastions (floors, walls, doorways only).
4. Block out the well shaft and the channel stub.
5. Walk the two extremes in a normal run (street entrance, north court) so the
   scale can be judged before any detail work.

Nothing in this list touches the existing courtyard geometry, materials or lights.

## Colour and silhouette notes

- The street should be **brighter** than the fort at first — daylight, cloth awnings,
  warm plaster — so entering the gate is a step into shade. The contrast is the
  first scare, before anything supernatural happens.
- The north court should be **colder and emptier** than the main courtyard. Same
  stone, no torches, lower fog. The player should feel the fort getting older as
  they walk in.

## Build status

| Zone | Status |
|---|---|
| A. Bazaar street | **blocked out** — frontages, awnings, torana, trees, city beyond |
| B. Main courtyard | built (foundation) |
| C. Diwan-e-Aam | built; north door cut through the back wall |
| D. North court | **blocked out** — neck, arcade, kitchen, stores, tank, stair mouth |
| E. East wing interior | facade only |
| F. West wing interior | facade only |
| G. Four bastions | gate bastions only, no interiors |
| H. Well shaft + channels | stair mouth only, no descent |

The route now runs street → gate → courtyard → hall → neck → north court in one
continuous walk. Bastion and wing interiors are next, then the shafts.
