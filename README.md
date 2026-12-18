# Mobile Fighter Game Template

[![Godot Headless CI](https://github.com/quintox/mobile-fighter-game-template/actions/workflows/ci.yml/badge.svg)](https://github.com/quintox/mobile-fighter-game-template/actions/workflows/ci.yml)

A lightweight, data-driven 2D fighting game engine template built for **Android and iOS**, featuring a simplified 3-button control scheme (**Punch**, **Kick**, **Special**) inspired by classic mobile arcade fighters.

## Overview

Traditional fighting game architectures rely on heavy 6-button input parsers and tightly coupled character scripts. This template separates **core deterministic combat mechanics** from **character definitions**, allowing new fighters, move lists, and AI profiles to be added via declarative configuration files without modifying engine code.

### Key Design Goals
* **Mobile-First 3-Button Input System:** Virtual directional stick paired with **Punch (`P`)**, **Kick (`K`)**, and **Special (`SP`)** actions, supporting directional modifiers (`Neutral + SP`, `Forward + SP`, `Down + SP`), auto-combos, and input buffering.
* **Frame-Accurate Combat Engine:** Fixed 60 FPS simulation tick decoupling combat logic from rendering frame rates, complete with startup/active/recovery frame windows, disjointed hitboxes/hurtboxes, hitstop, and block/hitstun states.
* **Data-Driven Fighter Pipeline:** Fighters are defined via external schemas (stats, frame data, hitbox coordinates, sprite animations, and special move triggers) so multiple games or rosters can be built on top of the same core engine.
* **Modular Single-Player AI:** Configurable behavior trees / state-based AI opponents with adjustable reaction windows, spacing logic, and difficulty tiers.

---

## Repository Architecture

```text
mobile-fighter-game-template/
├── core/                  # Deterministic combat simulation, frame clock, and state machines
│   ├── combat/            # Hitbox/hurtbox collision solver, damage, hitstop, and knockback
│   ├── input/             # 3-button input buffer, directional parser, and combo chains
│   ├── state_machine/     # Generic finite state machine and base state
│   └── ai/                # (Planned) Single-player AI decision engine and difficulty profiles
├── entities/              # Base Fighter controller and data-driven resource loader
│   └── states/            # Fighter states (Idle, Walk, Attack, Hitstun)
├── fighters/              # Self-contained fighter definitions (configs, frame data, assets)
│   └── dummy_striker/     # (Planned) Reference fighter; its moves are built in code for now
├── ui/                    # Mobile touch controls, HUD (health/super meters), and debug overlays
├── scenes/                # Training arena, match loop, and character select templates
└── tests/                 # Automated unit tests for input buffering, frame data, and state transitions
```

---

## Roadmap

The roadmap is tracked on the [GitHub Project board](https://github.com/users/quintox/projects/1). Each phase is a milestone:

| Phase | Scope |
|---|---|
| [Phase 1: Core Engine Foundation](https://github.com/quintox/mobile-fighter-game-template/milestone/1) | Fixed-timestep loop, fighter FSM, hitbox/hurtbox collision, data-driven fighter schema |
| [Phase 2: 3-Button Mobile Controls & Combat Depth](https://github.com/quintox/mobile-fighter-game-template/milestone/2) | Input buffer, 3-button move resolver, hitstop/pushback/super meter, touch controls |
| [Phase 3: AI & Match Flow](https://github.com/quintox/mobile-fighter-game-template/milestone/3) | AI opponent, match lifecycle, automated test coverage |

To report a bug or propose a feature, [open an issue](https://github.com/quintox/mobile-fighter-game-template/issues/new/choose) with the matching form.

---

## Getting Started

### Requirements
* [Godot 4.8](https://godotengine.org/download)
* [uv](https://docs.astral.sh/uv/) (for lint and format; installs [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) on first use)

### Run the training arena
Open the project in Godot and run it. The main scene is `scenes/training_stage.tscn`.

### Make targets
```bash
make tests          # import the project and run the headless test suite
make lint           # format-check, then gdlint all tracked .gd files
make format         # gdformat all tracked .gd files
make format-check   # fail if any file needs formatting
make android-build  # debug APK to build/ (needs an "Android" preset in export_presets.cfg)
```
Set `GODOT=/path/to/godot` if Godot is not on your `PATH`.

## License

MIT License — see `LICENSE` for details.
