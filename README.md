# Absorber Tactics

A turn-based 2D fighting game inspired by **absorber-style** combat mechanics and **Yomi Hustle**. Players select moves simultaneously, and resolution is determined by **type advantages**, **frame data**, and **stance management**.

## Core Mechanics

### Simultaneous Action Selection
Each turn, both fighters choose a move at the same time. Moves resolve based on their type interactions and frame data. This creates a deep mind-game layer — you're not just picking moves, you're reading your opponent.

### Type Triangle (Rock-Paper-Scissors)
```
  STRIKE  →  beats  →  GRAB
    ↑                     |
    |                     ↓
  GUARD  ←  beaten by ←  GRAB
    |
    └─ blocks STRIKE (chip damage + frame advantage)
```

- **Strike > Grab**: Strikes interrupt grab attempts
- **Grab > Guard**: Grabs break through defensive stances  
- **Guard blocks Strike**: Blocking deals only chip damage and gives the defender frame advantage

### Frame Data
Every move has:
- **Startup Frames**: How long before the move becomes active (lower = faster)
- **Active Frames**: How long the hitbox is out
- **Recovery Frames**: Vulnerability window after the move
- **Hit Stun**: How many frames the opponent is frozen on hit
- **Frame Advantage on Hit**: `hit_stun - recovery` — determines tempo control

When two moves of the same type clash, the **faster** move (lower effective startup) wins. Effective startup = `move_startup - frame_advantage_from_last_turn`.

### Combo System
- Landing a hit gives you **frame advantage** for the next turn
- If your advantage is large enough, your next move effectively starts before the opponent can react
- Consecutive hits increase a **combo counter**, adding +2 damage per combo hit
- Combos break when you lose frame advantage or the opponent successfully guards

### Stun
- Moves with **hit stun ≥ 8** cause a **stun state**
- Stunned fighters can **only guard** on the next turn (at full effectiveness)
- This creates guaranteed punish opportunities after landing a big hit

### Feinting
- **Feint moves** bait the opponent without committing to an attack
- If the opponent guards a feint → feinter gets **+3 frame advantage** (wasted guard)
- If the opponent attacks into a feint → feinter takes full damage (high risk)
- Mind game: is the opponent really attacking, or just feinting?

### Stance Switching
- You can switch your fighting school as your action for the turn
- Switching changes your entire moveset
- **Risk**: If hit while switching, you take **50% damage** (reduced by transition stance)
- **Reward**: Access to a completely different set of moves with different properties

## Fighting Schools

### Iron Fist (Strike School) 🔴
Balanced striking with reliable damage and moderate speed.

| Move | Type | Startup | Damage | Hit Stun | Frame Adv |
|------|------|---------|--------|----------|-----------|
| Jab | Strike | 3f | 8 | 4 | +1 |
| Cross | Strike | 5f | 15 | 6 | +1 |
| Uppercut | Strike | 7f | 22 | 9 | +2 |
| Iron Guard | Guard | 2f | - | - | +4 on block |
| Feint Jab | Feint | 3f | - | - | +3 on bait |

### Swift Wind (Speed School) 🟢
Fastest moves in the game with lower damage but excellent frame advantage.

| Move | Type | Startup | Damage | Hit Stun | Frame Adv |
|------|------|---------|--------|----------|-----------|
| Quick Slash | Strike | 2f | 6 | 3 | +1 |
| Gale Strike | Strike | 4f | 12 | 5 | +2 |
| Tornado Kick | Strike | 6f | 18 | 7 | +3 |
| Wind Parry | Guard | 1f | - | - | +4 on block |
| Feint Slash | Feint | 2f | - | - | +3 on bait |

### Stone Wall (Grapple School) 🔵
Slow but devastating grabs that bypass guards, plus the strongest defense.

| Move | Type | Startup | Damage | Hit Stun | Frame Adv |
|------|------|---------|--------|----------|-----------|
| Stone Grip | Grab | 5f | 10 | 5 | +1 |
| Mountain Throw | Grab | 7f | 20 | 8 | +2 |
| Earthquake Slam | Grab | 9f | 28 | 10 | +3 |
| Fortress Stance | Guard | 1f | - | - | +4 on block |
| Feint Grab | Feint | 5f | - | - | +3 on bait |

## Getting Started

### Requirements
- [Godot 4.2+](https://godotengine.org/download)

### Running
1. Clone this repository
2. Open the project in Godot 4
3. Press F5 or click "Play" to run

### Controls
- Click move buttons to select your action each turn
- Hover over moves to see detailed frame data and descriptions
- "START FIGHT" to begin, "REMATCH" to replay

## Project Structure
```
absorber-tactics/
├── project.godot              # Godot project config
├── scenes/
│   └── main.tscn              # Main game scene
└── scripts/
    ├── main.gd                # Game manager, UI, turn flow
    ├── move_data.gd           # MoveData class (frame data, damage, type)
    ├── school_database.gd     # All school/move definitions
    ├── fighter_state.gd       # Fighter runtime state
    ├── combat_resolver.gd     # Turn resolution logic
    └── ai_controller.gd       # AI opponent (weighted random)
```

## Architecture

### Turn Flow
```
INTRO → SELECTION → RESOLUTION → RESULT → SELECTION → ... → GAME_OVER
```

1. **Selection**: Player picks a move; AI picks simultaneously
2. **Resolution**: Combat resolver determines outcome based on type + speed
3. **Result**: Damage applied, frame advantage updated, stun checked
4. **Loop**: Next turn begins with updated state

### Combat Resolution Priority
1. Stance switches resolve first (special case)
2. Feints resolve next
3. Type advantages checked (Strike/Grab/Guard triangle)
4. If same type: frame data comparison (effective startup)
5. If tied speed: both trade at 50% damage

## Future Ideas
- Local 2-player mode
- More fighting schools (e.g., Shadow Arts, Holy Light)
- Loadout system (pick 2 schools before a match)
- Match-based progression
- Move unlocks and customization
- Online multiplayer
- Animated sprites and VFX
- Sound effects and music
- Tournament/campaign mode
