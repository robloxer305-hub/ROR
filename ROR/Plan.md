# Reign Of Revengers Full Audit and Refactor Plan

## 1. Project Baseline

- Project: Reign Of Revengers (ROR)
- Local root: `C:\Users\User\Documents\ROR`
- Live Studio place: ROR
- Place ID: `92998016162314`
- Universe ID: `10781855511`
- Studio state: Edit mode
- Rojo source: `src/`
- Rojo project: `default.project.json`
- Toolchain: Rojo 7.7.1 via Aftman
- Source baseline:
  - 564 `.luau` source files
  - Approximately 113,421 source lines
  - ServerScriptService: 81 files
  - ServerStorage: 226 files
  - ReplicatedStorage: 137 files
  - StarterPlayer: 50 files
  - StarterGui: 39 files
  - Workspace: 30 files

## 2. Audit Objective

Transform the project into a modular, scalable Luau architecture while preserving 100% of existing gameplay behavior, UI behavior, persistence keys, remote names, attributes, CollectionService tags, asset references, and hard-coded Studio paths.

This is a migration, not a rewrite. Existing third-party modules and asset-only hierarchies remain intact unless their code is proven unused or directly coupled to a target system.

## 3. Complete Audit Scope

### 3.1 Server services

The audit covers the existing entry points and feature folders under:

- `src/ServerScriptService/`
- `src/ServerStorage/`
- `src/Workspace/`
- `src/ReplicatedStorage/`
- `src/StarterPlayer/`
- `src/StarterGui/`
- `src/ReplicatedFirst/`

Priority systems include:

- Player data and ProfileService persistence
- Autosave, migrations, leaderstats, and value folders
- Gangs, gang ranks, invites, codes, and profile persistence
- Lobby queues and teleport matchmaking
- Combat, damage, hitboxes, M1/M2, block, parry, stun, and immunity
- Fighting styles
- Character modes
- Dash, movement, grip, lock-on, ragdoll, and health
- Inventory, emotes, clothes, codes, styles, and deliveries
- Modes, gang specifications, gang shouts, and tools
- Day/night, realism, rain/wind, UI, chat, radio, and admin systems
- Workspace NPC, bike, fire, motor, and quest scripts
- Third-party modules and their local wrappers

### 3.2 Dependency inventory

For every Script, LocalScript, and ModuleScript, record:

- Runtime location and Rojo role
- Purpose and public API
- `require` dependencies
- Reverse dependencies
- RemoteEvents and RemoteFunctions
- BindableEvents and BindableFunctions
- Shared tables
- Instance attributes
- CollectionService tags
- Deep or hard-coded hierarchy lookups
- Heartbeat, RenderStepped, Stepped, loops, and spawned threads
- Connections requiring cleanup
- DataStore and ProfileService usage
- Assets and IDs referenced by scripts

### 3.3 Architecture findings

#### Large-scale duplication

- Character animation scripts are duplicated across many gang folders.
- Mode server and client implementations are repeated for each mode.
- Combat-style implementations exist in both ReplicatedStorage and ServerStorage.
- Multiple inventory, emote, dash, mode, and UI implementations exist in different containers.
- 27 exact duplicate character animation files and 28-file duplicate groups are already visible.
- Many exact and near-exact copies are likely to represent the same implementation under several historical paths.

#### Monolithic entry points

- Gang client is approximately 2,403 lines.
- ProfileService is approximately 2,130 lines.
- Gang service is approximately 576 lines.
- Main style combat scripts exceed 1,000 lines each.
- Gang, lobby, and combat scripts mix networking, persistence, domain state, validation, and UI.

#### Fragmented networking

- RemoteEvent, RemoteFunction, and folder creation is scattered across feature scripts.
- Multiple scripts search for or create the shared `Remotes` folder.
- Remotes are optional or fallback-created, making startup order fragile.
- Remote names and payload contracts must be catalogued before consolidation.

#### Hierarchy coupling

- Deep `WaitForChild` chains are widespread.
- Scripts redundantly search for ProfileService, GangService, modules, remotes, and UI objects.
- Hard-coded game hierarchy paths increase the risk of broken Rojo synchronization.
- Attribute and CollectionService tag usage spans movement, combat, ragdoll, immunity, and punishment.

#### Performance hotspots

- 526 dependency/hierarchy matches were found across 406 files.
- 256 heartbeat/render-stepped/task-loop matches were found across 164 files.
- Possible hot paths include combat raycasts, hitboxes, CollectionService lookups, instance searches, rain/wind, anti-fling, and autosave.
- Long-lived loops and connections need explicit lifecycle ownership.
- Some code may perform unbounded or per-frame work in tight gameplay loops.

#### Backups and legacy copies

- ServerStorage contains backup implementations of active scripts.
- `Modes legacy` exists alongside active mode folders.
- The project contains style, mode, gang, and tool copies in multiple containers.
- No copy will be deleted until runtime ownership and references are proven.

## 4. Proposed Modular Structure

```text
src/
  ReplicatedStorage/
    Shared/
      Constants/
      Types/
      Networking/
      Remotes/
      Table/
      Math/
      Character/
      Config/
    Assets/
      Combat/
      Modes/
      Styles/
      Characters/
      Effects/
      UI/
    Modules/
      ThirdParty/

  ServerScriptService/
    Bootstrap.server.luau
    Services/
      Data/
      Gang/
      Lobby/
      Combat/
      Modes/
      Styles/
      Emotes/
      Delivery/
      Players/
      Admin/
      Punishment/
      Chat/
      Ragdoll/
      Settings/
      Lighting/

  ServerStorage/
    ServerModules/
      GangService/
      Combat/
      Persistence/
      Configuration/

  StarterPlayer/
    StarterPlayerScripts/
      Client/
        Boot/
        Controllers/
        Combat/
        Gang/
        Lobby/
        Modes/
        Inventory/
        Emotes/
        UI/
    StarterCharacterScripts/
      Movement/
      CombatState/
      Ragdoll/
      Animation/

  StarterGui/
    Components/
    Controllers/
    Views/
```

## 5. Dependency Architecture

```text
Shared constants, types, and remote registry
                    |
                    v
Client controllers and UI modules
                    |
                    v
Client RemoteEvent / RemoteFunction dispatch
                    |
                    v
Server services
                    |
                    v
ServerStorage domain modules
                    |
                    v
ProfileService / DataStore persistence
```

Rules:

- Server code is authoritative for combat, damage, gangs, data, purchases, and validation.
- Client code owns input, prediction, UI, effects, camera, and presentation.
- Shared modules must not depend on client-only or server-only containers.
- ServerStorage modules must not depend on StarterPlayer or StarterGui.
- UI modules must not contain domain authority or persistence logic.
- Third-party modules remain leaf dependencies unless a compatibility wrapper is required.

## 6. Compatibility Contracts

The migration must preserve:

- Existing RemoteEvent names
- Existing RemoteFunction names
- Existing Remote payloads and return values
- Existing profile store names and keys
- Existing `DataVersion` behavior
- Existing leaderstats names and folders
- Existing custom attributes
- Existing CollectionService tag names
- Existing UI names and ScreenGui hierarchy
- Existing animation IDs
- Existing asset, tool, NPC, and Workspace references
- Existing queue names and matchmaking behavior
- Existing style and mode selection behavior

Before moving code, add a compatibility manifest containing remote names, attributes, tags, profile keys, and repeated hard-coded paths.

## 7. Migration Phases

### Phase 1 - Read-only dependency audit

1. Generate a full script inventory.
2. Catalogue entry points and lifecycle ownership.
3. Build a cross-file dependency graph.
4. Catalogue remotes, bindables, attributes, tags, ProfileService stores, and hard-coded paths.
5. Identify exact and near-exact duplicate implementations.
6. Separate active files from backups and legacy copies.
7. Record baseline gameplay behavior and playtest cases.

### Phase 2 - Compatibility layer

1. Create shared constants for remote names.
2. Create shared attributes and tag constants.
3. Create a central remote registry/bootstrap.
4. Add compatibility aliases for every existing remote name.
5. Add module/cache wrappers for frequently required dependencies.
6. Preserve legacy paths until all active references are migrated.

### Phase 3 - Consolidate persistence

1. Extract player data schema and migration logic.
2. Preserve ProfileService store names and namespace behavior.
3. Preserve autosave intervals and debounce behavior.
4. Preserve leaderstats and custom value-folder synchronization.
5. Centralize save, retry, leave, and shutdown handling.
6. Remove duplicate save implementations from backup and tool scripts.

### Phase 4 - Server domain services

1. Split GangController networking from GangService domain logic.
2. Split lobby queue state, matchmaking, and teleport orchestration.
3. Split player setup, status, admin, and punishment systems.
4. Consolidate style and mode services.
5. Consolidate ragdoll and character lifecycle handling.
6. Keep every existing public remote operational during migration.

### Phase 5 - Combat modularization

1. Extract shared combat types and constants.
2. Extract damage and health resolution.
3. Extract hitbox and raycast helpers.
4. Extract block, parry, stun, immunity, and air-state logic.
5. Extract M1/M2 and ability orchestration.
6. Extract shared VFX and sound dispatch.
7. Replace repeated style copies with style modules and thin entry points.
8. Preserve mode-specific overrides and tuning values exactly.

### Phase 6 - Movement and character state

1. Consolidate dash implementations.
2. Separate input, velocity, state, and presentation.
3. Consolidate directional movement and sprint logic.
4. Consolidate grip and lock-on state.
5. Consolidate ragdoll enter/exit and constraint lifecycles.
6. Centralize character-added and character-removing cleanup.

### Phase 7 - UI modularization

1. Extract reusable UI theme and style helpers.
2. Extract component factories.
3. Split UI construction from server request handling.
4. Preserve existing ScreenGui names and toggle behavior.
5. Clean up UI connections on player respawn/gui destruction.

### Phase 8 - Runtime optimization

1. Cache services and repeated module references.
2. Replace repeated deep hierarchy searches with startup/character caches.
3. Centralize collection-tag event handling.
4. Use bounded update intervals for non-frame-critical systems.
5. Remove duplicate spawned loops.
6. Disconnect player, character, UI, and render connections.
7. Avoid remote traffic for presentation-only state.
8. Preserve replication and observable behavior.

### Phase 9 - Duplicate cleanup

1. Prove copies are inactive or duplicate.
2. Quarantine backups and legacy copies.
3. Remove exact duplicates only after all entry points are migrated.
4. Preserve assets and configuration that are not executable scripts.
5. Update Rojo mappings and Studio references.

### Phase 10 - Verification and handover

1. Sync and build the project through Rojo.
2. Validate every mapped instance exists in Studio.
3. Verify no missing remotes, modules, or hard-coded paths.
4. Review Studio output for errors.
5. Run server and client playtests.
6. Save after verified changes.

## 8. Refactor Implementation Standards

- Make small, reversible changes.
- Batch coherent edits per system.
- Preserve behavior before optimizing it.
- Add type annotations only where they reflect real runtime values.
- Avoid unnecessary casts and speculative API rewrites.
- Cache service references at module scope.
- Require modules once and reuse the returned table.
- Keep initialization deterministic.
- Add explicit cleanup for spawned threads and connections.
- Treat untrusted remotes as server-authoritative inputs.
- Validate types and bounds in every RemoteFunction/RemoteEvent handler.
- Use server-controlled timing and state.
- Do not change tuning values unless behavior is intentionally gated.
- Do not alter DataStore keys or schema during unrelated edits.

## 9. Required Verification Matrix

| Area | Required checks |
|---|---|
| Rojo sync | All `src/` paths map to the correct DataModel services |
| Server startup | No missing modules, remotes, or folders |
| Player join | Data loads, profile remains active, leaderstats appear correctly |
| Player leave | Data saves once and profile releases safely |
| Autosave | Existing interval and debounce behavior remain intact |
| Gangs | Create, invite, respond, leave, disband, ranks, kicks, and invite codes |
| Lobby | Queue, normalize, match, teleport, timeout, cancellation, and rollback |
| Combat | M1/M2, damage, block, parry, stun, immunity, knockback, and ragdoll |
| Styles | Buy, equip, activate, and use every existing style |
| Modes | Every mode activates and exposes the same abilities and visuals |
| Movement | Sprint, jump, dash, directional movement, lock-on, and grip |
| UI | Every menu opens/closes, buttons work, and respawn cleanup is correct |
| Ragdoll | Enter, exit, constraints, NPC behavior, and character respawn |
| Admin | Commands, permissions, logging, and broadcasts |
| Emotes | Selection, execution, inventory, and cleanup |
| Codes | Redeem and validate all existing code types |
| Workspace | NPC, bike, delivery, radio, fire, motor, and quest scripts remain functional |

## 10. Studio Playtest Checklist

Before declaring a migration complete:

- Start in Studio Edit mode and sync the project.
- Open the Output window and confirm there are no startup errors.
- Test one player join and leave.
- Test autosave and a forced leave save.
- Test gang creation and invite flow.
- Test lobby queues and match cancellation.
- Test combat against an NPC and against a second player.
- Test at least one combat style and every mode currently reachable.
- Test dash, sprint, block, parry, ragdoll, and knockback.
- Test inventory, style selection, emotes, codes, and settings.
- Test client reconnect/respawn cleanup.
- Test server shutdown/save behavior.
- Review the MicroProfiler for hot-path regressions.
- Confirm no missing assets or broken remotes.

## 11. Rollback and Safety

- Perform changes in small, reversible batches.
- Keep compatibility shims until live usage is verified.
- Do not delete original implementations in the same batch as extraction.
- Preserve asset-only directories and third-party module internals.
- Validate after each system migration.
- Stop and isolate a system if startup behavior or gameplay parity fails.
- If Studio has unsaved changes, only save after verification and never publish unless explicitly requested.

## 12. Implementation Progress

The following low-risk compatibility work is implemented and under validation:

- Added `src/ReplicatedStorage/Shared/Contracts.luau` for shared remote, attribute, tag, and ProfileStore contract names.
- Added `src/ServerScriptService/Bootstrap/RemoteRegistry.server.luau` for deterministic creation of existing remotes while preserving legacy names.
- Added `src/ServerScriptService/Bootstrap/ProfileServiceResolver.luau` and migrated the active ProfileService discovery blocks that previously repeated the same four-container search.
- Migrated GangController and LobbyServer remote names to shared contracts.
- Updated GangController remote creation helpers to reuse remotes created by the compatibility registry instead of creating duplicate instances.
- The Rojo project has built successfully after the compatibility and persistence changes.
- Verified the live Studio place contains `ReplicatedStorage.Shared.Contracts`, `ServerScriptService.Bootstrap.RemoteRegistry`, and `ServerScriptService.Bootstrap.ProfileServiceResolver`.
- Saved the staged compatibility changes to Roblox as place version 5.
- Extracted shared `CharacterState`, `CombatState`, and `UIHelpers` modules.
- Updated all 12 exact duplicate combat-server implementations to use shared Perfect Dodge detection.
- Updated the dash module to use shared knockdown/block/dash-state checks and weak character-keyed velocity cleanup.
- Updated the Gang client UI primitives to use shared UI helper implementations.
- Saved the movement, combat, and UI staged changes to Roblox as place version 6.
- Added R6/R15 rig guards to the R6-only animate, body-tilt, and ragdoll scripts.
- Prevented the client ragdoll setup from changing Shape on MeshPart heads.
- Completed a live Studio Playtest verification pass.
- The rerun confirmed R15 player startup no longer reproduces the earlier
  MeshPart `Shape`, R6 `Torso`, or `RootJoint` crashes.
- Remaining Studio-only warnings are environment/third-party issues:
  DataStore API access disabled, unapproved asset IDs, plugin script-injection
  denial, and third-party plugin/CoreGui network/game-name requests.
- Saved the verified rigguard build to Roblox as place version 7.
- Extracted shared `CharacterState` and `CombatState` modules.
- Updated the dash module to use shared character-state checks.
- Updated all 12 exact duplicate combat-server implementations to delegate Perfect Dodge detection to `CombatState`.
- Added weak character-keyed velocity cleanup and player-removal cleanup for dash state.

Remaining work is intentionally staged through the migration phases in this document. Backups, legacy copies, asset-only folders, and duplicate combat implementations are still preserved until proven inactive or behaviorally equivalent.

## 13. Duplicate and Legacy Cleanup Progress

- Generated an exact duplicate inventory: 46 duplicate SHA-256 groups across the source tree.
- Confirmed that many high-volume groups are intentional copies for gang assets, character animation folders, mode Tool/StarterGear hierarchies, UI assets, and ServerStorage asset variants.
- Confirmed `ServerScriptService/Data/SaveToolsBackup.server.luau` is backup implementation with a distinct live save entry point and now exits explicitly instead of running alongside it.
- Confirmed `ServerScriptService/Optimizer (Disabled)/Optimizer.server.luau` is under a folder literally named disabled but still executes as a ServerScript; it now exits explicitly.
- Left `Modes legacy`, `ModesPack`, gang starter packs, character animation folders, asset-only UI folders, and third-party module variants intact because they are live hierarchy assets or could be behaviorally/parentage-dependent.

## 14. Runtime Optimization Progress

- Added `src/ReplicatedStorage/Shared/RuntimeScheduler.luau` as a single Heartbeat-owned scheduler for bounded client/server updates.
- Reduced R6 body-tilt updates from every Heartbeat to 30 Hz.
- Reduced the anti-camera watchdog from every RenderStepped to 5 Hz.
- Reduced anti-fling velocity clamping from every Heartbeat to 20 Hz.
- Preserved anti-fling player lifecycle cleanup and character removal behavior.
- The Rojo build passes after the scheduler migration.
- Saved the runtime optimization pass to Roblox as place version 9.

## 15. Final Verification Handover

- Final post-runtime Rojo build passes.
- Studio playtest confirmed a live player join and character spawn.
- Verified leaderstats, player stats, PlayerGui, Backpack combat tool, shared
  remotes, shared contracts, and RuntimeScheduler in server/client trees.
- Verified the R15 player setup does not reproduce the previous R6-only
  `Shape`, `Torso`, or `RootJoint` crashes.
- Known Studio/environment warnings remain:
  DataStore APIs unavailable from Studio,
  unapproved or mismatched asset IDs,
  plugin script-injection denial,
  and ProfileService mock/offline behavior.
- Manual publish testing should enable Studio API access for the experience
  only after the creator approves the required permissions.

## 16. Behavior Matrix Verification

- Live server snapshot confirmed one player character and six leaderstats.
- Confirmed the player received the Combat tool in the Backpack.
- Confirmed gang remotes: CreateGang, RespondInvite, LeaveGang, DisbandGang,
  GetMyGangSummary, InvitePrompt, and GangStateChanged.
- Confirmed lobby remotes: LobbyQueueRequest, LobbyMatchFound, and
  LobbyMatchCancelled.
- Confirmed style/case remotes: GetSlotsRF, SaveSlotRF,
  GetSlotOwnershipRF, RequestUnlockSlotRF, GetActiveSlotRF,
  SetActiveSlotRF, SlotOwnershipUpdated, GetItem, BuyCase, and BuyLuckyCase.
- Confirmed Codes, Chat, and Delivery remotes exist.
- Confirmed RuntimeScheduler and Shared Contracts exist in live
  ReplicatedStorage.
- Remaining behavioral checks requiring manual or multi-player interaction:
  actual gang mutations, lobby teleport, combat damage/parry, style purchase,
  DataStore leave save, and rollback/cancellation flows.

## 17. Coding-Phase Mode Tool Modularization

- Added `src/ReplicatedStorage/Shared/ModeToolActivation.luau`.
- The module preserves the existing 120-second Tool cooldown, existing
  `Cooldown` and `CooldownEnd` attributes, `ActivateAbility` bindable event,
  Tool equipped/activated handlers, and dynamic `tool.Name` mode lookup.
- Migrated 29 byte-identical awakening Tool activation scripts under Gang
  starter packs and `ServerStorage/ModesPack` to thin shared-module wrappers.
- Left unrelated gang-shout cooldown implementations untouched.
- The code-only Rojo build passes.

## 33. Coding-Phase AbilityBusy State Modularization

- Added `src/ServerScriptService/Bootstrap/AbilityStateController.luau`.
- Extracted AbilityBusy freeze/restore logic from the monolithic server entry.
- Preserved original WalkSpeed, AutoRotate, JumpPower/JumpHeight, `_AbilityBusy`
  attributes, and `_AbilityBusy`-owned Disabled instance cleanup.
- Preserved Player and workspace NPC attachment behavior.
- Converted the AbilityBusyController server script to a thin startup wrapper.
- The code-only Rojo build passes.

## 27. Script and LocalScript Naming Cleanup

- Renamed 159 generic `Script`, `LocalScript`, and `ModuleScript` filenames
  to feature-parent-based names such as `BalanceBase.server.luau`,
  `Gbutton.client.luau`, and `BikeGuySys.server.luau`.
- Normalized 86 legacy/double-suffix filenames.
- Removed malformed patterns including `.lua.server.luau`,
  `.lua.client.luau`, `.lua.luau`, `.cleint.luau`, and
  `.server.lua.server.luau`.
- Preserved all `.server.luau`, `.client.luau`, and module `.luau`
  conventions.
- Verified zero remaining generic or malformed script names.
- Final Rojo build passes after renaming.

## 28. Live Roblox Studio Instance Name Sync

- Synced generic and suffix-derived script instance names in the open Studio
  place with the cleaned VS Code/Rojo source structure.
- Renamed Live Studio scripts so feature parents own meaningful names, for
  example `Rbutton` and `Gbutton` instead of `RbuttonClient`/`GbuttonClient`.
- Verified Studio has zero script instances named exactly `Script`,
  `LocalScript`, or `ModuleScript`.
- Verified Studio has zero script instance names containing `.lua`,
  `.cleint`, `.server`, or `.client` suffix residue.
- Representative live paths now use cleaned names:
  `ReplicatedStorage.Styles.Combat.SkillsGUI.SkillsUI.R.Rbutton.Rbutton`
  and `ReplicatedStorage.Styles.Combat.SkillsGUI.SkillsUI.G.Gbutton.Gbutton.Gbutton`.
- Saved the Studio place as version 22 after name synchronization.

## 29. Final Filename and Studio Sync Cleanup

- Renamed the remaining `GripSYS.lua.cleint.client.luau` file to
  `GripSYS.client.luau`.
- Verified zero remaining malformed script suffixes in `src/`.
- Verified zero generic or malformed script instance names remain in the live
  Studio DataModel.
- Final post-sync Rojo build passes.

## 30. Complete Change Ledger

### Compatibility and shared infrastructure

- Added `src/ReplicatedStorage/Shared/Contracts.luau` for shared remote,
  attribute, tag, and ProfileStore contract names.
- Added `src/ServerScriptService/Bootstrap/RemoteRegistry.server.luau` for
  deterministic remote creation and compatibility.
- Added `src/ServerScriptService/Bootstrap/ProfileServiceResolver.luau` for
  deterministic ProfileService discovery.
- Migrated GangController and LobbyServer remote names to shared contracts.
- Migrated GangController remote creation helpers to reuse existing remotes.
- Added `src/ReplicatedStorage/Shared/RuntimeScheduler.luau` for bounded
  30 Hz, 20 Hz, and 5 Hz runtime updates.
- Added `src/ServerScriptService/Bootstrap/AbilityStateController.luau` for
  centralized AbilityBusy freeze and restore behavior.

### Combat and character state

- Added `src/ReplicatedStorage/Shared/CharacterState.luau`.
- Added `src/ReplicatedStorage/Shared/CombatState.luau`.
- Updated all 12 exact combat-style Perfect-Dodge implementations to use
  `CombatState.isPerfectDodging`.
- Updated Dash to use shared knockdown, blocking, Disabled, and AbilityBusy
  checks.
- Added weak character-keyed Dash velocity cleanup and player-removal cleanup.
- Added R6-only rig guards to R6 character animation and ragdoll scripts.
- Prevented Ragdoll client setup from setting `Shape = Ball` on R15 MeshParts.
- Preserved R6 ragdoll constraint behavior for R6 Humanoid rigs.

### UI and effects

- Added `src/ReplicatedStorage/Shared/UIHelpers.luau`.
- Centralized Gang UI corner, stroke, shadow, and scaled-text helpers.
- Added `src/ReplicatedStorage/Shared/RotatingUIGradient.luau`.
- Centralized green, red, orange, and metallic MainMenu gradient loops.
- Added `src/ReplicatedStorage/Shared/TextColorCycler.luau`.
- Centralized red, green, and orange MainMenu text cycling.
- Preserved the richer live StarterGui StyleFrame implementation separately
  because it contains slot ownership and payout behavior.

### Tool, mode, and ability duplication

- Added `src/ReplicatedStorage/Shared/ModeToolActivation.luau`.
- Migrated 29 exact mode awakening Tool activation copies.
- Preserved 120-second cooldowns, cooldown attributes, BindableEvents,
  Equipped/Activated handlers, and dynamic Tool-name mode lookup.
- Added `src/ReplicatedStorage/Shared/AbilityToolController.luau`.
- Migrated 28 JawBreaker client copies.
- Preserved the 8-second cooldown, Tool GUI, stun/Busy/Disabled guards,
  UnequipTools behavior, animation, and RemoteEvent activation.
- Added `src/ReplicatedStorage/Shared/GangShoutToolController.luau`.
- Migrated 14 gang shout client copies.
- Preserved gang-specific shout event names and 120-second cooldown behavior.
- Left all duplicated gang shout and JawBreaker server combat implementations
  intact pending behavior parity review.

### Case, style, and payout systems

- Added `src/ReplicatedStorage/Shared/CaseSpinController.luau`.
- Migrated two exact ServerStorage StyleFrame simple spinners.
- Added `src/ServerScriptService/StylesServer/CaseSpinService.luau`.
- Centralized BuyCase and BuyLuckyCase handling.
- Added `src/ServerStorage/ModuleScripts/CaseRewardService.luau`.
- Added `src/ServerScriptService/StylesServer/CaseRewardBootstrap.server.luau`.
- Centralized GetItem handling for both legacy remote locations.
- Preserved 2-second reward debounce, tool replacement, clone delay,
  `Origin = "Case"`, 100/60/30/15 weights, rarity colors, and reveal timing.

### Persistence and runtime cleanup

- Consolidated repeated ProfileService module discovery blocks.
- Gated `SaveToolsBackup.server.luau` so it cannot run alongside the active
  SaveTools implementation.
- Gated `Optimizer (Disabled)/Optimizer.server.luau` because it remains inside
  ServerScriptService despite its folder name.
- Replaced frame-critical anti-fling, camera watchdog, and R6 body tilt loops
  with bounded shared scheduler updates.
- Preserved anti-fling player cleanup and character removal behavior.

### Script filename and Studio synchronization

- Renamed 159 generic `Script`, `LocalScript`, and `ModuleScript` source files
  to feature-parent names.
- Fixed 86 malformed/double-suffix source filenames.
- Fixed the remaining malformed GripSYS script name.
- Verified zero generic/malformed source filenames remain.
- Synced live Studio script instance names to the cleaned naming conventions.
- Verified zero generic or malformed script instance names remain in Studio.
- Saved the Studio place as version 22 after the name synchronization pass.
- Later naming cleanup and post-sync verification led to place version 23.

### Bike changes: explicitly reverted

- Reverted all Bike no-op, qPerfectionWeld, and horn modularization attempts.
- Removed `BikePartUtility`, `PerfectionWeld`, and `BikeHornController`.
- Restored the original Bike no-op, qPerfectionWeld, and horn scripts.
- Bike behavior and implementation remain unchanged by the refactor.

## 31. Remaining Work and Future Improvements

### High priority

- Consolidate the remaining monolithic combat style servers.
- Extract and centralize damage resolution, hitboxes, block, parry, ragdoll,
  stun, immunity, M1/M2, ability, knockback, and VFX dispatch.
- Consolidate the 28 JawBreaker server implementations and 12 style combat
  server implementations.
- Modularize 14 mode server/client implementations into thin entry points
  plus shared mode modules.
- Split Gang, Lobby, PlayerSetup, Data, Admin, Punishment, Ragdoll, Emote,
  Delivery, and Settings domains.
- Consolidate gang UI, lobby UI, inventory, emote, shop, case, and mode UI.
- Finish centralizing remote creation and move remaining handlers to named
  bootstrap/service modules.
- Replace repeated deep `WaitForChild` chains with startup caches.
- Add explicit lifecycle cleanup to remaining Heartbeat, RenderStepped,
  Stepped, spawned thread, and delayed task paths.
- Remove or quarantine remaining backups and legacy copies after proving that
  they are inactive.
- Consolidate active SaveTools implementations and preserve all store keys,
  schema versions, autosave intervals, and leave/shutdown behavior.

### Medium priority

- Consolidate character animation folders and R6/R15 ownership.
- Consolidate gang specification scripts and gang starter-pack asset variants.
- Consolidate style Tool server implementations.
- Consolidate style skill buttons and ability UI frames.
- Replace legacy `:connect()` usage with `:Connect()` across surviving scripts.
- Replace repeated hard-coded asset, remote, tag, and attribute strings with
  shared constants.
- Remove unused variables, dead functions, duplicate comments, and speculative
  fallback code.
- Improve Luau type annotations where runtime types are known.
- Replace broad loops with bounded updates where behavior permits.
- Consolidate rain/wind, loading-screen, footstep, and camera controllers.
- Audit third-party modules before changing implementation internals.

### Safe next code improvements

1. Start with shared combat damage/hitbox/block/parry modules.
2. Consolidate one mode as a pilot, then apply only behaviorally equivalent
   patterns to the remaining modes.
3. Split GangController networking from GangService domain logic.
4. Split Lobby queue state, matchmaking, teleport, timeout, and rollback.
5. Consolidate ProfileService persistence behind one service contract.
6. Split UI construction from remote requests and domain authority.
7. Centralize CollectionService tag registration and AttributeChanged handlers.
8. Consolidate character respawn/cleanup logic.
9. Remove exact duplicate scripts only after entry-point verification.
10. Leave Bike systems unchanged until explicit behavior verification.

## 32. Verification Backlog

### Server startup

- Confirm every module, remote, Folder, Tool, asset, and hard-coded path exists.
- Confirm no startup errors are introduced by thin wrappers.
- Confirm no duplicate RemoteEvents or RemoteFunctions remain active.

### Player lifecycle and persistence

- Test join, character spawn, leave, and server shutdown saves.
- Test ProfileService profile load/active/release behavior.
- Test all existing autosave intervals and debounce timing.
- Test leaderstats and custom value-folder synchronization.
- Enable Studio API access only for publish verification after the creator
  approves it.

### Gangs and lobby

- Test gang create, invite, respond, leave, disband, ranks, kicks, and invite
  codes.
- Test lobby queue normalization, enqueue/dequeue, match creation, teleport,
  timeout, cancellation, and rollback.

### Combat and character

- Test M1/M2, damage, block, parry, stun, immunity, knockback, Ragdoll, and
  combat state cleanup.
- Test JawBreaker client/server behavior and all four style servers.
- Test every mode server/client activation, cutscene, animation, VFX, and
  cooldown.
- Test dash, sprint, jump, grip, lock-on, ragdoll, and respawn cleanup.
- Test player and NPC AbilityBusy freeze/restore behavior.

### UI and purchases

- Test Shop, inventory, emotes, codes, settings, style selection, cases,
  lucky cases, slot ownership, tool replacement, and buy remote decrements.
- Test every animated gradient and text cycle for visual regression.
- Test ScreenGui cleanup on death/respawn and repeated GUI mounting.

### Multiplayer and performance

- Test two-player combat and gang/lobby flows.
- Test NPC and Workspace scripts.
- Review MicroProfiler CPU/GPU/memory behavior.
- Confirm no remote, task, thread, or connection leaks remain.

## 24. Coding-Phase Rotating Gradient UI Helper

- Added `src/ReplicatedStorage/Shared/RotatingUIGradient.luau`.
- Migrated the exact green 45-degrees-per-second PlayButton gradient pair
  under `ServerStorage/MainMenu` and `ServerStorage/UIPresets`.
- Preserved the exact green `ColorSequence`.
- Left style, shop, title, and image-label gradients separate because their
  speeds and color sequences differ.
- The code-only Rojo build passes.

## 25. Coding-Phase Remaining MainMenu Gradient Pairs

- Migrated exact red StyleButton, orange ShopButton, and metallic TitleLabel
  pairs in `ServerStorage/MainMenu` and `ServerStorage/UIPresets`.
- Preserved speeds of 60, 50, and 40 degrees per second respectively.
- Preserved exact red-blue, orange-yellow, and gunmetal-silver sequences.
- The shared `RotatingUIGradient` remains the only gradient loop owner.
- The code-only Rojo build passes.

## 23. Coding-Phase Central Case Spin Purchase Service

- Added `src/ServerScriptService/StylesServer/CaseSpinService.luau`.
- The service owns `CaseRemotes.BuyCase` and
  `CaseRemotes.BuyLuckyCase`.
- Preserved the positive-balance checks and decrements for `Spins` and
  `LuckySpins`.
- Added a short per-player duplicate-request guard without changing remote
  names or payload behavior.
- Converted `BuyCase.server.luau` to a thin service bootstrap.
- The code-only Rojo build passes.

## 21. Coding-Phase Duplicate Case Spin UI

- Added `src/ReplicatedStorage/Shared/CaseSpinController.luau`.
- The shared controller preserves the 100/60/30/15 style weights, rarity
  colors, 35-frame reveal loop, 1-second cooldown, and BuyCase/GetItem
  remote flow.
- Migrated the two exact ServerStorage StyleFrame simple spinners to thin
  shared-module wrappers.
- Left the richer live `StarterGui/MainMenu/StyleFrame/Main.client.luau`
  implementation unchanged because it includes slot ownership and payout logic.
- The code-only Rojo build passes.

## 22. Coding-Phase Central Case Reward Service

- Added `src/ServerStorage/ModuleScripts/CaseRewardService.luau`.
- Added `src/ServerScriptService/StylesServer/CaseRewardBootstrap.server.luau`.
- Preserved the 2-second player debounce, ServerStorage.Tools lookup,
  removal of existing case styles, 0.1-second clone delay, `Origin = "Case"`
  attribute, and duplicate-backpack prevention.
- Bound both legacy remote locations: `CaseRemotes.GetItem` and
  `Remotes.GetItem`.
- Quarantined the old duplicate GetItem server entry points with `return`.
- The code-only Rojo build passes.

## 18. Coding-Phase JawBreaker Modularization

- Added `src/ReplicatedStorage/Shared/AbilityToolController.luau`.
- The shared controller preserves the 8-second cooldown, tool hotbar overlay,
  stun/AbilityBusy/Disabled guards, UnequipTools behavior, and JawBreaker
  animation/RemoteEvent activation flow.
- Migrated all 28 duplicate JawBreaker client scripts under Gang starter packs
  to thin shared-module wrappers.
- Existing JawBreaker server combat scripts remain intact because their
  damage, hitbox, and ragdoll behavior is not safe to extract as an assumed
  shared implementation.
- The code-only Rojo build passes.

## 19. Coding-Phase Gang Shout Modularization

- Added `src/ReplicatedStorage/Shared/GangShoutToolController.luau`.
- The shared controller preserves the 120-second cooldown, existing
  `Cooldown`/`CooldownEnd` attributes, `ActivateAbility` bindable event,
  Tool equipped/activated handlers, and per-gang RemoteEvent firing.
- Migrated 14 gang shout client copies across `GangShoutPack` and Gang starter
  packs to thin shared-module wrappers.
- Gang-specific event names remain unchanged.
- Existing gang shout server scripts remain intact.
- The code-only Rojo build passes.

## 20. Coding-Phase R6 Animation Rig Guards

- Added `src/ReplicatedStorage/Shared/RigGuards.luau`.
- Added R6 guards to 20 exact legacy character/mode animation controllers
  under `ReplicatedStorage/CharactersFolder` and `ReplicatedStorage/Modes`.
- R15 characters now return before R6-only `Torso` and shoulder/hip/neck
  `WaitForChild` chains execute.
- Preserved R6 behavior for scripts whose `Humanoid.RigType` is R6.
- The code-only Rojo build passes.

## 21. Coding-Phase Duplicate Case Spin UI

- Added `src/ReplicatedStorage/Shared/CaseSpinController.luau`.
- Migrated two exact ServerStorage StyleFrame simple spinners.
- Preserved 100/60/30/15 style weights, rarity colors, 35-frame reveal,
  1-second cooldown, and BuyCase/GetItem remotes.
- Left the richer StarterGui StyleFrame implementation unchanged.

## 22. Coding-Phase Central Case Reward Service

- Added `src/ServerStorage/ModuleScripts/CaseRewardService.luau`.
- Added `src/ServerScriptService/StylesServer/CaseRewardBootstrap.server.luau`.
- Preserved 2-second debounce and existing ServerStorage.Tools replacement behavior.
- Bound both `CaseRemotes.GetItem` and `Remotes.GetItem`.

## 23. Coding-Phase Central Case Spin Purchase Service

- Added `src/ServerScriptService/StylesServer/CaseSpinService.luau`.
- Preserved BuyCase/BuyLuckyCase names and Spins/LuckySpins decrements.
- Converted BuyCase to a thin bootstrap.

## 24. Coding-Phase MainMenu Rotating Gradients

- Added `src/ReplicatedStorage/Shared/RotatingUIGradient.luau`.
- Migrated exact green, red, orange, and metallic MainMenu gradient pairs.
- Preserved exact speeds and ColorSequences.

## 25. Coding-Phase MainMenu Gradient Cleanup

- Centralized remaining exact red, orange, and metallic MainMenu gradient pairs.
- Preserved each speed and color sequence.

## 26. Coding-Phase MainMenu Text Color Cyclers

- Added `src/ReplicatedStorage/Shared/TextColorCycler.luau`.
- Migrated red Style, green Play, and orange Shop text pairs.
- Preserved each palette and 1-second linear tween cadence.
- The code-only Rojo build passes.

