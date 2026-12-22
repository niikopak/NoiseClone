# Chaser / Clone Mod for Super Mario 64 (sm64coopdx)

A configurable challenge mod for **Super Mario 64** (`sm64coopdx`) that spawns a relentless Clone mimicking your every move and chasing you across every level.
Made with AI!

---

## 🎮 Gameplay Overview

* **Relentless Pursuit:** Shortly after you enter a stage or start moving, a Clone spawns and follows your exact path and actions.
* **Fully Customizable:** Adjust difficulty presets, individual clone nerfs, spawn timing, and chase audio directly from the in-game Mod Menu.
* **Co-op Ready:** Built for `sm64coopdx` so you can test your platforming skills solo or alongside friends.

## Key Features

* **Path-Following Pursuit:** The clone replicates your jumps, swimming, flying, and animations with a configurable delay, sprinting in blue state to close the distance.
* **Behavioral Stages & Modes:**
  * **Normal & Blue Chase:** Standard path-following pursuit and catch-up dashes.
  * **Rage Mode:** Triggered after prolonged chasing, boosting speed and adding lightning trails and sudden mid-chase pauses.
  * **Black Mode:** Darkness mode featuring the "Eye" mechanic (freeze when the Eye opens), mid-air lunges, escalating hallucinations, a second glitchy clone (*Duo Problems*), and a coin bribe escape system.
  * **Rainbow Mode & Chaos Randomizer:** Star-powered rainbow clone with upward rainbow beams and a chaos timer that mutates gameplay settings on the fly.
* **Overdrive Mechanic:** A survival countdown timer that grants the clone **+1000% speed** upon expiration, extendable by performing warps, collecting coins, and grabbing Stars.
* **Unified Settings UI (`/noise-clone`):**
  * Smooth rounded interface backed by an untextured 3D N64 secret room scene.
  * Live description cards for every setting and difficulty preset (*Easy*, *Normal*, *Hard*, *Very Hard*, *Impossible*).
  * Unsaved-change highlighting with exit confirmation protection.
  * Real-time preview card for clone skins (*NOISE*, *Doppelganger*, *Shadow Ray*, *Grace Eye*) and visual overlays.
* **Customizable HUD Timers:** 4 visual styles (including a combined analog clock with three color-coded outlined hands), time precision formatting, scale slider, and independent screen positioning.

---

## Commands & Controls

### Chat Commands
* `/noise-clone` — Open or close the unified settings menu (also accessible via the standard pause *Mod Menu*).

### `/noise-clone` Menu Navigation

| Input | Action |
| :--- | :--- |
| **D-Pad / Stick (Up / Down)** | Navigate through menu items |
| **D-Pad / Stick (Left / Right)** | Adjust sliders, toggles, and cycle skins |
| **L / R Triggers** | Switch tabs (`General`, `Skins & FX`, `Chase`, `Rage`, `Black`, `Rainbow/???`, `Nerfs`) |
| **A Button (Jump)** | Activate button / quick-save changes (`Apply & Save Settings`) |
| **B Button (Attack)** | Close menu (warns first if there are unsaved changes; press again to discard) |
| **Z Trigger** | Unlock / toggle the secret rainbow tab (`???`) |

---

## 📦 Installation & Asset Structure

1. Download the latest release (`.zip` file or mod folder).
2. Open your `sm64coopdx` directory and navigate to the `mods` folder.
3. Place the mod file/folder inside `mods`.
4. Ensure your custom audio and texture assets are placed inside `sound/` and `textures/`:

### `sound/` Folder (`.ogg` format)
* `chase_normal.ogg` — Normal stage chase music
* `chase_rage.ogg` — Rage Mode stage music
* `chase_black.ogg` — Black Mode stage music
* `chase_rainbow.ogg` — Rainbow Mode stage music
* `chase_only.ogg` — Single continuous track used when *Single Track Mode* is enabled
* `menu_theme.ogg` — Quiet background theme played inside the `/noise-clone` menu
* `button-select.ogg` — UI navigation and selection sound effect

### `textures/` Folder (`.png` format)
* `clone_skins.png` — Horizontal 4-frame sprite sheet for live skin previews (*NOISE*, *Doppelganger*, *Shadow Ray*, *Grace Eye*)
* `clock.png` — Clock face texture used by the *Triple Clock* timer skin
* `black_eye.png`, `graceEye.png`, `stop.png`, `warning.png` — State, warning, and eye overlays

5. Launch **sm64coopdx**, host a lobby, and enable the mod in the **Mods** menu.

---

## 🛠️ Compatibility

* **Supported Port:** `sm64coopdx`
* **ROM Hacks:** Compatible with most custom levels and ROM hacks.

## Reference

Noise from Doors Roblox
