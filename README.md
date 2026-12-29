# SMELTFALL

A fast, violent, PS1-styled first-person shooter built in Godot 4.8.

You are the last war-frame of a foundry that has started worshipping itself. Cut and shoot your way down to its furnace heart.

## Requirements

- Godot 4.8 stable (standard build)
- Git and Git LFS
- Python and gdtoolkit (`pipx install gdtoolkit`)

## Getting started

```bash
git clone <repo-url>
cd smeltfall
git lfs install
git lfs pull
godot --headless --path . --import
godot --path .
```

## Default controls

| Action | Key |
|---|---|
| Move | WASD or arrow keys |
| Run | Shift (hold while moving) |
| Jump / wall jump | Space |
| Dash | Q |
| Slide (while running) / ground slam (in air) | Ctrl |
| Fire / alt fire | LMB / RMB |
| Melee / parry | F |
| Weapons | 1-4, mouse wheel |
| Restart from checkpoint | R |

## Documentation

| File | Contents |
|---|---|
| [GDD.md](GDD.md) | Game design: movement, weapons, enemies, scoring |
| [ARCHITECTURE.md](ARCHITECTURE.md) | How the code and scenes are organised |
| [ART_STYLE.md](ART_STYLE.md) | PS1 look, shader, asset budgets, audio |
| [ROADMAP.md](ROADMAP.md) | Milestones and exit criteria |
| [AGENTS.md](AGENTS.md) | Rules for AI coding agents |
| [PR.md](PR.md) | Branches, commits, pull requests |
