# FLUTTE 2D

FLUTTE rebuilt as a fast 2D side-scroller (Godot 4.7.2): your painted levels, Flute,
the ninjas, snails, spiders, floaters and Claus the Bear, with the 3D look kept by
rendering every model's animations into sprite sheets. The movement and combat take
their feel from Hollow Knight: Silksong (dash, wall jump, pogo bounce, hit-stop),
with bright, Kirby-style effects.

## Controls
| | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | A/D or arrows | stick / D-pad | joystick (left side) |
| Jump / double jump / wall jump / swim | Space, Z | A | JUMP |
| Staff (hold Up = up-slash) | X, J | X | STAFF |
| Tail spin (hold Down in the air = bounce) | V | Y | TAIL |
| Dash (dodges attacks) | C, Shift | B / RB | DASH |
| Heal (10 bamboo -> +30 HP) | hold F | LB | HEAL |
| Ball form on/off (roll + jump into enemies) | E / R / B | RT / LT (or click a stick) | BALL |

## Levels
1. **Lantern Garden** - ends with the bamboo catapult that flings Flute into the sky.
2. **Cloud Isles** - floating islands made from the 3D island models; floaters (the
   yellow-and-white fish), lanterns and a **crossbow** pick-up (STAFF shoots 12 bolts).
3. Lily Pond, 4. Sunken Ruins, 5. Deep Grotto, 6. Claus the Bear.

## Ball form
Press BALL to curl up. Roll fast (DASH = speed burst), jump and double jump. Rolling into
an enemy or landing on one hurts it (you bounce off). If you get hit you are knocked
out of the ball. STAFF or TAIL pops you out and attacks.

## Editing
- **Levels:** `scripts/level.gd` -> `LEVELS`. Every number is a pixel in that level's painting
  (same format as the old `flutte_arena.gd`). Sky levels (`"sky": true`, Cloud Isles) use
  metres instead and place island pictures from `art/islands/` (walkable tops in `ISLANDS`).
- **3D models -> pictures:** islands, the catapult and Flute's ball were rendered from their
  `.glb` files with a small Python renderer (front view, slight top-down tilt).
- **Sky background:** `art/levels/cloud_sky.png` (swap in any wide picture).
- **Character art:** `art/sprites/*.png + .json`, made from the `.glb` models by
  `tools/bake_sprites.gd` (run in the old 3D project) + `tools/pack_sprites.py`.
- **Feel:** speeds, jump heights and timings are constants at the top of `scripts/player.gd`.

## Building
Every push runs `.github/workflows/build-web.yml`. Open **Actions**, wait for the green check,
download **FLUTTE-2D-web**, and upload that zip to itch.io (check "played in the browser").
