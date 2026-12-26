# Four Legends: Until Dawn — Testing & Performance Report (v1.4.0)

## Automated Headless Verification (Godot 4.3.stable.official)
Executed via `godot4 --headless --path /home/antigravity/four-legends res://scenes/TestRunner.tscn`.

### Core Test Suite Results: **62 PASSED, 0 FAILED** (zero script errors)
- Clock, 100-night Campaign, 4 warriors, weapons, ammo auto-switch, pickups, revival, 9 zombie types, AI combat, 600-tick horde stress test, Victory/Defeat, upgrades, achievements, Save/Load & export/import roundtrip, MainMenu & ResultScreen
- **4 Unique Tanks** in Endless Siege & Training: **M1 Abrams** (`10` cannon / `MG ∞`), **M2 Bradley** (`18` cannon / `MG ∞`), **Leopard 2** (`12` cannon / `MG ∞`), **Tiger I** (`10` cannon / `MG ∞`)
- **ALL TANKS / EXIT ALL** command, AI crew convoy support, smooth warrior-tank switching, unlimited right advance past `x=3000`, `100`-zombie escalating waves, and wave-by-wave leveling for both zombies & tanks
- Android `DEVICE_ID_EMULATION` double-tap dedup, dedicated 3-button tank/mech deck, 1-frame tap latches, and reverse-kite turret tracking
- **Transformer Merge (`MERGE MECH` / `SPLIT`):** Combines all 4 tanks into the towering **Omega Titan Mech** with **SUPER MG ∞** (quad-stream piercing storm, unlimited ammo) + **Omega Beam** Mega Cannon (`20` + `+4/wave`), `92%` damage reduction, and clean split back into all 4 visible tanks
- **Air Support (`F-35B` & `APACHE`):** Hovering **F-35B Lightning II** launching curved **Havoc Missiles** + tilted **AH-64 Apache** firing **30mm Chain Gun & Hydra Rockets** + on-demand **`AIRSTRIKE`** button
- **Wave-by-Wave Leveling:** New waves level up **zombies (`LV.X`)**, **all 4 tanks (`LV.X`)**, **Omega Titan Mech (`LV.X`)**, **F-35B (`LV.X`)**, and **Apache (`LV.X`)** together

### Visual QA (Xvfb Software OpenGL @ 1280x720)
- Captured & inspected `08_omega_mech_air_support.png` (Omega Titan Mech blasting quad-stream SUPER MG ∞ & Omega Beam while hovering F-35B fires Havoc Missiles and Apache fires Hydra Rockets) and `09_four_tanks_airstrike.png` (all 4 tanks separated back in formation with active overhead air support).

### Requires Physical Device Testing (Not Executed in Cloud VM)
- Multi-touch ergonomics and frame-time profiling on physical Android phones/tablets with 100 zombies + 4 tanks / Omega Mech + F-35B + Apache firing simultaneously.
- Hardware audio & vibration motor feel; native Windows 10/11 desktop launch.
