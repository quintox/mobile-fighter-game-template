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

### Phase 1: Core Engine Foundation (In Progress)
- [x] Project structure and architecture specification
- [x] Fixed-timestep 60 FPS simulation loop
- [x] Fighter Finite State Machine core states (`Idle`, `Walk`, `Attack`, `Hitstun`)
- [ ] Additional fighter states (`Jump`, `Blockstun`, `Knockdown`)
- [x] Frame-based Hitbox / Hurtbox collision system with debug visualizer
- [ ] Data-driven fighter schema and reference `dummy_striker` character

### Phase 2: 3-Button Mobile Controls & Combat Depth
- [x] Input buffer queue (8-frame leniency window)
- [ ] 3-button move resolver (`P`, `K`, `SP` + directional modifiers + target combos)
- [x] Hitstop and super meter generation
- [ ] Pushback and corner clamping
- [x] Responsive on-screen touch controls
- [ ] Customizable touch button layout

### Phase 3: AI & Match Flow
- [ ] State-based AI opponent with configurable aggression and reaction delay
- [ ] Complete match lifecycle (round timer, KO detection, round transitions)
- [ ] Automated test suite covering state transitions and combo windows

---

## Getting Started

### Requirements
* [Godot 4.8](https://godotengine.org/download)

### Run the training arena
Open the project in Godot and run it. The main scene is `scenes/training_stage.tscn`.

### Run the tests headless
```bash
godot --headless --import
godot --headless -s res://tests/test_runner.gd
```

## License

MIT License — see `LICENSE` for details.
