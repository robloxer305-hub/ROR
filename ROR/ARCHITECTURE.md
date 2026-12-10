# ROR - Reign of Revengers Architecture

> Scope: This document describes the code and assets present in this repository and the current live-place structure observed through Rojo/Roblox Studio. It does not infer missing systems. Unverified behavior is labeled `[TODO / Incomplete]`.

## 1. Project Overview & Runtime Architecture

### 1.1 Project identity

- **Project name:** ROR (Reign of Revengers)
- **Workspace root:** `C:\Users\User\Documents\ROR`
- **Roblox place:** ROR
- **Place ID:** `92998016162314`
- **Universe ID:** `10781855511`
- **Source format:** Rojo project rooted at `src/`
- **Primary build tooling:** Rojo 7.7.1 via Aftman
- **Additional toolchain:** Rokit/Lune 0.11.2
- **Live Studio role:** the open place is synchronized with the repository hierarchy

The project is an action/fighting experience built around:

- melee combat, M1 and M2 actions, blocking, parries, dodges, knockback, ragdoll, and abilities;
- equipable fighting styles: Combat, Karate, Acrobatic, and KungFu;
- character modes and awakening cutscenes;
- gangs, gang ranks, invites, leaderboards, and gang shout effects;
- lobby matchmaking and teleporting;
- player data, inventory, codes, emotes, delivery, bikes, and progression systems;
- first-person/third-person UI and camera feedback for combat, movement, and modes.

The exact public genre label, monetization model, and target audience are not stored in a project manifest. These details are `[TODO / Incomplete]`.

### 1.2 Trust model

The repository follows a mixed-authority model:

```mermaid
flowchart LR
    I[User Input<br/>Mouse/Keyboard/Touch] --> C[Client LocalScripts]
    C -->|FireServer / InvokeServer| R[RemoteEvents / RemoteFunctions]
    R --> S[Server Scripts and Modules]
    S -->|Validation, state mutation, DataStores| D[Profiles / DataStores / Attributes / Tags]
    S -->|FireClient / FireAllClients| R
    R --> C
    C -->|Animation, UI, Camera, Local VFX| P[Player Feedback]
```

- **Server-authoritative:** gang state, profile/data persistence, lobby queue/match rules, style purchases and slots, style combat resolution, damage/ragdoll decisions, grip/carry state, modes, and match teleporting.
- **Client-responsive:** input detection, animation playback, cooldown labels, camera shake, local UI updates, sprint/dash presentation, mobile controls, and combat visual/audio feedback.
- **Shared/presentational:** ReplicatedStorage modules and assets are used to provide reused constants, controllers, combat state helpers, effects, sounds, hitboxes, and module implementations.

The server does not yet validate every client payload uniformly. Several large combat and mode scripts accept action strings and perform server-side state checks, but exploit/desync hardening should be completed before production. `[TODO / Incomplete]`

### 1.3 Rojo / Studio mapping

`default.project.json` maps repository folders into DataModel services:

| Repository path | Roblox DataModel destination |
|---|---|
| `src/Workspace` | `Workspace` |
| `src/Players` | `Players` |
| `src/Lighting` | `Lighting` |
| `src/MaterialService` | `MaterialService` |
| `src/ReplicatedFirst` | `ReplicatedFirst` |
| `src/ReplicatedStorage` | `ReplicatedStorage` |
| `src/ServerScriptService` | `ServerScriptService` |
| `src/ServerStorage` | `ServerStorage` |
| `src/StarterGui` | `StarterGui` |
| `src/StarterPack` | `StarterPack` |
| `src/StarterPlayer/StarterPlayerScripts` | `StarterPlayer.StarterPlayerScripts` |
| `src/StarterPlayer/StarterCharacterScripts` | `StarterPlayer.StarterCharacterScripts` |
| `src/Teams` | `Teams` |
| `src/SoundService` | `SoundService` |
| `src/TextChatService` | `TextChatService` |

Build instructions in `README.md`:

```bash
rojo build -o "ROR.rbxlx"
rojo serve
```

The project also contains `aftman.toml` for Aftman tooling and `rokit.toml` for Rokit/Lune.

### 1.4 Source scale

The current source inventory contains **582 code files**:

| Execution type | Count |
|---|---:|
| `Script` | 197 |
| `LocalScript` | 282 |
| `ModuleScript` | 103 |
| **Total** | **582** |

The inventory includes legacy, duplicate, asset-adjacent, and disabled/backup code. Counts are source files, not live-instance counts.

---

## 2. Complete File & Folder Inventory

### 2.1 Top-level source tree

```text
src/
├── ReplicatedFirst/
│   └── ApexOptimizer.client.luau
├── ReplicatedStorage/
│   ├── Anims/
│   ├── Bike/
│   ├── CharactersFolder/
│   ├── CodesReplicatedStorage/
│   ├── Effects/
│   ├── EmotesReplicatedStorage/
│   ├── GangShouts/
│   ├── Hitboxes/
│   ├── Modes/
│   ├── Modules/
│   ├── Nil.luau
│   ├── OriginalCharacters/
│   ├── Remotes/
│   ├── Shared/
│   ├── Sounds/
│   ├── Styles/
│   └── Tools/
├── ServerScriptService/
│   ├── AbilityBusyController/
│   ├── AdminsSystem/
│   ├── AntiFling/
│   ├── BikeGuySys/
│   ├── Bootstrap/
│   ├── ClothesSys/
│   ├── CodesServerScriptService/
│   ├── Data/
│   ├── Debugger/
│   ├── DeliverySys/
│   ├── EmoteSys/
│   ├── Gang Specs.lua/
│   ├── GripStreakService.Sys/
│   ├── GripSys/
│   ├── GroupSys/
│   ├── Modes Scripts/
│   ├── Optimizer (Disabled)/
│   ├── PlayerSetup/
│   ├── Punisher/
│   ├── R6Ragdoll/
│   ├── Realism Mod/
│   ├── Roblox _Discord Chat/
│   ├── SettingsData/
│   └── StylesServer/
├── ServerStorage/
│   ├── Backups/
│   ├── Basic Hit/
│   ├── Block Break/
│   ├── Block Hit/
│   ├── Combat/
│   ├── Gang Specs/
│   ├── GangShoutPack/
│   ├── InventoryClient.client.luau
│   ├── LegacyToolsData.server.luau
│   ├── Modes Scripts/
│   ├── ModesPack/
│   ├── ModuleScripts/
│   ├── SaveTools.server.luau
│   ├── Tools/
│   └── ToolsData/
├── StarterGui/
│   ├── Bar/
│   ├── BikeGUI/
│   ├── CodeGui/
│   ├── EmotesGui/
│   ├── HUD/
│   ├── Inventory/
│   ├── MainMenu/
│   ├── Match/
│   ├── MobileGUI/
│   ├── Quest GUI/
│   ├── ScreenGui/
│   ├── SettingsGui/
│   └── StatsGUI/
├── StarterPlayer/
│   ├── StarterCharacterScripts/
│   └── StarterPlayerScripts/
├── Workspace/
│   ├── 4/
│   ├── BDShinichiroCustom/
│   ├── Bosses/
│   ├── Characters/
│   ├── Debris/
│   ├── DeliverHere/
│   ├── Draken/
│   ├── Enemies/
│   ├── FX/
│   ├── Lives/
│   ├── Map/
│   ├── Menu place/
│   ├── MenuCam/
│   ├── Mikey/
│   ├── Model/
│   ├── Npcs/
│   └── Radio/
├── Lighting/
├── MaterialService/
├── Players/
├── Teams/
├── SoundService/
├── StarterPack/
└── TextChatService/
```

### 2.2 Major code entry points

| Area | Representative entry points |
|---|---|
| Player data | `src/ServerScriptService/Data/Data/init.server.luau`, `src/ServerScriptService/Data/SaveTools.server.luau` |
| ProfileService | `src/ServerScriptService/ProfileService.luau`, `src/ServerScriptService/Bootstrap/ProfileServiceResolver.luau` |
| Gangs | `src/ServerScriptService/GangController.server.luau`, `src/ServerStorage/ModuleScripts/GangService.luau` |
| Lobby | `src/ServerScriptService/LobbyServer.server.luau`, `src/StarterGui/Match/MatchSys/MatchSys.client.luau` |
| Combat styles | `ReplicatedStorage/Styles/{Combat,Karate,Acrobatic,KungFu}/...` |
| Character modes | `src/ServerScriptService/Modes Scripts/*.server.luau`, `src/ServerStorage/Modes Scripts/*.server.luau`, `src/ReplicatedStorage/Modes/*` |
| Character state | `src/ReplicatedStorage/Modules/Character/init.luau`, `src/ReplicatedStorage/Modules/Character/Ragdoll.luau` |
| Ragdoll | `src/ServerScriptService/R6Ragdoll/init.server.luau`, `src/ServerScriptService/R6Ragdoll/RagdollBuilder.luau` |
| Dash/movement | `src/StarterPlayer/StarterCharacterScripts/Dash.client.luau`, `src/ReplicatedStorage/Modules/Dash.luau` |
| Ability busy | `src/ServerScriptService/AbilityBusyController/AbilityBusyController.server.luau`, `src/ServerScriptService/Bootstrap/AbilityStateController.luau` |
| Codes | `src/ServerScriptService/CodesServerScriptService/CodesServer.server.luau` |
| Emotes | `src/ServerScriptService/EmoteSys/EmotesServer.server.luau` |
| Settings | `src/ServerScriptService/SettingsData/SettingsData.server.luau` |
| Styles/cases | `src/ServerScriptService/StylesServer/StylesServer.server.luau`, `src/ServerScriptService/StylesServer/BuyCase.server.luau` |
| Inventory/UI | `src/StarterGui/Inventory/Manager/init.client.luau`, `src/StarterGui/MainMenu/StyleFrame/Main.client.luau` |
| Admin | `src/ServerScriptService/AdminsSystem/AdminHandler.server.luau` |
| R6/R15 | R6-specific scripts are guarded by rig checks in shared/character controllers |

### 2.3 ModuleScript inventory

The major custom/shared modules include:

- `src/ReplicatedStorage/Shared/Contracts.luau`
- `src/ReplicatedStorage/Shared/CharacterState.luau`
- `src/ReplicatedStorage/Shared/CombatState.luau`
- `src/ReplicatedStorage/Shared/UIHelpers.luau`
- `src/ReplicatedStorage/Shared/RuntimeScheduler.luau`
- `src/ReplicatedStorage/Shared/ModeToolActivation.luau`
- `src/ReplicatedStorage/Shared/AbilityToolController.luau`
- `src/ReplicatedStorage/Shared/GangShoutToolController.luau`
- `src/ReplicatedStorage/Shared/CaseSpinController.luau`
- `src/ReplicatedStorage/Shared/RotatingUIGradient.luau`
- `src/ReplicatedStorage/Shared/TextColorCycler.luau`
- `src/ReplicatedStorage/Shared/RigGuards.luau`
- `src/ServerScriptService/Bootstrap/ProfileServiceResolver.luau`
- `src/ServerScriptService/Bootstrap/RemoteRegistry.server.luau`
- `src/ServerScriptService/Bootstrap/AbilityStateController.luau`
- `src/ServerStorage/ModuleScripts/GangService.luau`
- `src/ServerStorage/ModuleScripts/CaseRewardService.luau`
- `src/ServerScriptService/StylesServer/CaseSpinService.luau`

Community or third-party-style modules present under `ReplicatedStorage/Modules` include:

- Zone/ZonePlus
- RaycastHitboxV4
- FastCastRedux
- CameraShaker
- Bezier and BezierTweens
- BoatTween
- WindShake
- CraterEffects
- LightningBolt
- Debris
- PartCache
- Mouse2
- RocksModule/ModuleRock/RockScript
- Character/Ragdoll
- DamageModule
- Misc
- NPCFighter
- Items
- Settings
- Dash
- AfterImageModule

Ownership/source provenance for third-party modules is not fully documented in the repository. `[TODO / Incomplete]`

### 2.4 Complete code-file reference table

The table below is generated from the current `src/` inventory. It covers all 582 source files.

`Runtime Context` is inferred from Rojo mapping plus the script suffix/type. `Responsibility` is a concise path-based classification, not a claim that every implementation has been behaviorally inspected.

---

