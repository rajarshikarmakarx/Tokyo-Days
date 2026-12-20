# Implementation Plan: TOKYO DAYS

**Version:** 1.0  
**Date:** December 20, 2026  
**PRD Reference:** [PRD.md](file:///home/rishi/Coding/Doraemon-Game/PRD.md)  
**Concept Reference:** [concept.md](file:///home/rishi/Coding/Doraemon-Game/concept.md)  
**Visual References:** [references/](file:///home/rishi/Coding/Doraemon-Game/references)

---

## 1. Execution Strategy & Multi-Agent Coordination

Per [concept.md](file:///home/rishi/Coding/Doraemon-Game/concept.md) and [PRD.md](file:///home/rishi/Coding/Doraemon-Game/PRD.md), **Phase 0 (Technical Foundation)** MUST be completed sequentially and locked before parallelizing district, vehicle, character, and NPC work across agents.

### 1.1 Parallel Workstream Map (Post-Phase 0)

| Track | Scope | Owned Directories | Upstream Dependencies |
| :--- | :--- | :--- | :--- |
| **Track A: Player, Characters & UI** | `PlayerCharacter3D`, 1st/3rd camera rig, `CharacterManager` switching/NPC handoff, 4 main character rigs (`Nobita`, `Shizuka`, `Suneo`, `Gian`), minimal HUD & overlays | `core/player/`, `core/characters/`, `core/ui/`, `core/interaction/` | Phase 0 autoloads & interfaces |
| **Track B: World Chunks & Landmarks** | 5 modular district scenes (`residential`, `school`, `commercial`, `recreation`, `transport`), stylized shaders, interiors (Nobita's House, Convenience Store), interactive props | `world/chunks/`, `assets/models/`, `assets/shaders/` | `Interactable.gd`, `RoadAnchor.gd`, `ChunkMetadata.gd` |
| **Track C: Vehicles & Road Network** | `BaseVehicleController`, Kei Car, Hatchback, Sedan, Van, Bicycle, left-hand traffic road splines, traffic signals, railway level crossings | `core/vehicles/`, `world/road_network/` | `Mountable.gd` / `Drivable.gd`, `GameEvents.gd` |
| **Track D: NPCs & Main Cast Schedules** | `NPCAgent`, `MainCastSchedule`, `ScheduleComponent`, pedestrian/dog-walker/student spawners, ambient AI traffic vehicles, `NavigationAgent3D` setup | `core/npc/` | `CharacterManager.gd`, `TimeManager.gd`, World NavMesh |
| **Track E: Living World, Audio & Persistence** | Sky/sun/moon lighting, night window/streetlight controller, Weather VFX (`Sunny`, `Cloudy`, `Overcast`, `Rainy`), spatial audio zones, `SaveManager.gd`, Debug QA panel | `world/environment/`, `autoload/SaveManager.gd`, `autoload/WeatherManager.gd` | Phase 0 `GameEvents.gd` & `TimeManager.gd` |

### 1.2 Anti-Conflict Rules for Agents
1. **No direct cross-scene edits:** Agents building district chunks (`world/chunks/*`) must not edit `WorldRoot.tscn` or another district's `.tscn` directly. District chunks expose standardized `RoadAnchor` and `DistrictZone` nodes and are mounted by `WorldRoot.tscn` integration steps.
2. **Strict static typing in GDScript:** Every script uses explicit type annotations (`var speed: float = 0.0`, `func interact(actor: Node3D) -> void:`) so `godot --headless --check-only` catches interface mismatches immediately.
3. **Signal-only cross-system communication:** Systems communicate through `GameEvents` signals rather than hard-coded `get_node("/root/...")` scene paths.
4. **Shared `uid://` hygiene:** Always create resources/scenes inside Godot or keep relative/stable `res://` references cleanly organized under `res://core/`, `res://world/`, and `res://assets/`.

---

## 2. Phase 0: Technical Foundation & Contracts (Sequential Lock)

**Goal:** Establish the Godot 4 project skeleton, physics layers, input actions, autoload contracts, and base component interfaces.

### 2.1 Engine & Project Configuration (`project.godot`)
- **Engine:** Godot 4.3+ (Forward+ renderer for desktop stylized 3D + directional shadows + screen-space reflections on wet rain roads).
- **Input Map Actions:**
  - Movement: `move_forward` (`W`), `move_backward` (`S`), `move_left` (`A`), `move_right` (`D`), `sprint` (`Shift`), `jump` (`Space`)
  - Camera & Interaction: `interact` (`E`), `toggle_camera` (`V`), `sit_exit` (`Space` / `E` / movement)
  - Vehicles: `throttle` (`W`), `brake_reverse` (`S`), `steer_left` (`A`), `steer_right` (`D`), `handbrake` (`Space`), `vehicle_camera` (`V`)
  - System: `pause_menu` (`Escape`), `inventory_menu` (`Tab`), `debug_overlay` (`F3`, debug builds only)
- **Audio Buses (`default_bus_layout.tres`):** `Master` -> `Ambience`, `SFX`, `Vehicles`, `UI`.

### 2.2 Physics & Collision Layer Matrix

| Layer | Name | Collides With | Purpose |
| :--- | :--- | :--- | :--- |
| **1** | `WorldStatic` | Player, NPC, Vehicle, Camera | Ground, roads, buildings, walls, bridges, Open Lot pipes |
| **2** | `Player` | WorldStatic, Vehicle, NPC | Active player character body |
| **3** | `NPC` | WorldStatic, Player, Vehicle | Autonomous pedestrians & non-controlled main cast |
| **4** | `Vehicle` | WorldStatic, Player, NPC, Vehicle | Cars, vans, bicycles, ambient traffic |
| **5** | `Interactable` | InteractionRay (Layer 6 mask) | Doors, benches, pipes, vending machines, shops, NPC interact boxes |
| **6** | `CameraClip` | WorldStatic | SpringArm3D collision ray for third-person camera |
| **7** | `ZoneTrigger` | Player, Vehicle | District entry triggers, building transition doors, ambient audio zones |

### 2.3 Autoload Singletons & Contracts (`res://autoload/`)

1. **`GameEvents.gd`** — Central signal bus:
   - `signal time_changed(hour: int, minute: int, total_minutes: float)`
   - `signal day_phase_changed(phase: StringName)` (`&"morning"`, `&"afternoon"`, `&"evening"`, `&"night"`)
   - `signal weather_changed(new_weather: StringName)` (`&"sunny"`, `&"cloudy"`, `&"overcast"`, `&"rainy"`)
   - `signal district_entered(district_id: StringName, display_name: String)`
   - `signal character_switched(old_id: StringName, new_id: StringName)`
   - `signal interaction_prompt_changed(prompt_text: String, visible: bool)`
   - `signal vehicle_state_changed(is_driving: bool, vehicle: Node3D)`
   - `signal dialogue_line_requested(speaker_name: String, text: String, duration: float)`

2. **`TimeManager.gd`**
   - Maintains `current_minutes: float` (`0.0` to `1440.0`), `time_scale: float` (default ~24 real-world minutes = 1 in-game day, configurable), `paused: bool`.
   - Helper methods: `get_hour() -> int`, `get_minute() -> int`, `get_day_phase() -> StringName`, `set_time(hour: int, minute: int) -> void`.
   - Phase thresholds: Morning (`05:30–11:59`), Afternoon (`12:00–16:59`), Evening (`17:00–19:29`), Night (`19:30–05:29`).

3. **`WeatherManager.gd`**
   - State enum/StringName: `sunny`, `cloudy`, `overcast`, `rainy` (plus `snow` stubbed for M5).
   - Smooth blend factor (`rain_intensity: float`, `cloud_coverage: float`) emitted to environment/shaders.
   - Automatic schedule timer with manual override API `set_weather(weather_id: StringName, instant: bool = false)`.

4. **`CharacterManager.gd`**
   - Loads `CharacterData` resources for `nobita`, `shizuka`, `suneo`, `gian`.
   - Tracks `active_character_id: StringName = &"nobita"`.
   - `switch_character(target_id: StringName) -> void`:
     1. If active player is seated or driving, dismounts cleanly first.
     2. Captures current player character transform and converts that character back into an autonomous `MainCastNPC` at its current position (or target schedule anchor).
     3. Promotes the target `MainCastNPC` (or spawns it if off-map) into the active `PlayerCharacter3D` rig and emits `GameEvents.character_switched`.

5. **`SaveManager.gd`**
   - `save_game() -> Error` / `load_game() -> Error` using `user://save_data.json`.

### 2.4 Core Component Interfaces (`res://core/`)
- **`Interactable.gd`** (`Area3D` or `Node` component):
  - `@export var prompt_label: String`
  - `@export var interaction_priority: int = 0`
  - `func can_interact(actor: Node3D) -> bool`
  - `func get_prompt(actor: Node3D) -> String`
  - `func interact(actor: Node3D) -> void`
- **`Drivable.gd`** (interface/base class for cars & bicycles):
  - `func enter_driver(actor: Node3D) -> void`
  - `func exit_driver() -> Vector3` (returns safe right-hand-drive exit position)
  - `func get_speed_kmh() -> float`
  - `func is_motorized() -> bool`
- **`CharacterData.gd`** (`Resource`):
  - `id: StringName`, `display_name: String`, `scene_rig: PackedScene`, `home_anchor_id: StringName`, `height_scale: float`, `walk_speed_modifier: float`, `greeting_lines: Dictionary` (keyed by day phase).
- **`RoadAnchor.gd`** (`Marker3D` tool script):
  - Standardized chunk edge connector (`anchor_id`, `road_width`, `lane_count`, `is_left_hand_traffic: bool = true`).

### 2.5 Phase 0 Deliverables & Exit Check
- Godot 4 project opens cleanly with zero errors.
- `godot --headless --quit` validates all Phase 0 autoloads and base scripts.

---

## 3. Phase 1 (Milestone M1): Core Player, Camera, Time Lighting & Greybox Loop

**PRD Targets:** `FR-MOV-01`, `FR-MOV-02`, `FR-INT-01`, `FR-INT-02`, `FR-INT-04`, `FR-SIM-01`, `FR-SIM-02`, HUD Clock & Prompts.

### 3.1 Tasks
1. **Player Controller (`core/player/PlayerCharacter3D.gd`):**
   - `CharacterBody3D` state machine: `IDLE`, `WALK`, `RUN`, `SPRINT`, `JUMP_AIR`, `SEATED`, `DRIVING`.
   - Smooth acceleration/deceleration curves, slope handling (`floor_max_angle`), stair stepping, surface-material raycast for footstep SFX tags.
   - Placeholder/starter Nobita visual rig attached to `VisualRoot`.
2. **Dual Camera Rig (`core/player/CameraRig.gd`):**
   - Third-person spring-arm orbit camera (mouse look, smooth follow damping, Layer 6 collision).
   - First-person head-mount camera at eye height (hides head mesh on `VisualRoot`).
   - Instant toggle (`V`) preserving look yaw/pitch.
3. **Interaction Scanner (`core/player/InteractionRay.gd`):**
   - Combines forward look ray + short proximity sphere check so both small props (vending buttons) and large props (cars/benches) feel effortless to target.
   - Emits `GameEvents.interaction_prompt_changed`.
4. **Core Interactables (`core/interaction/`):**
   - `DoorInteractable.gd`: Hinged & sliding door tween + open/close SFX.
   - `SeatInteractable.gd`: Snaps actor to seat `Marker3D`, switches camera to relaxed orbit, exits cleanly on `interact` or movement input.
5. **Time & Sky Lighting Rig (`world/environment/SkyLightingRig.gd`):**
   - Procedural sky shader + `DirectionalLight3D` sun/moon curve driven by `TimeManager.current_minutes`.
   - Smooth shadow intensity and ambient light transitions across Morning -> Afternoon -> Dusk -> Night.
6. **Minimal HUD (`core/ui/MinimalHUD.tscn`):**
   - Top-right compact digital clock + phase/weather icon.
   - Contextual interaction prompt badge (`[E] <Action>`).
   - Transient district banner (`LocationIndicator`).
   - Greybox test gym (`world/test/GreyboxGym.tscn`) with stairs, test door, test bench, and surface strips.

### 3.2 M1 Exit Verification
- Playable greybox test: walk, sprint, jump, toggle 1st/3rd person, scrub time 00:00–23:59, open/close door, sit/stand on bench.

---

## 4. Phase 2 (Milestone M2): Main Characters, Residential & Recreation Vertical Slice

**PRD Targets:** `FR-CHR-01`–`03`, `FR-MOV-03`–`05`, `FR-INT-03`, `FR-INT-04`, `FR-INT-06`, `FR-SIM-03`, Residential & Recreation Districts.

### 4.1 Main Character Assets & Switching (`Track A`)
1. **Stylized 3D Rigs (`assets/models/characters/` & `core/characters/`):**
   - **Nobita (`nobita.tres`):** Bowl-cut hair, round glasses, yellow collared shirt, dark navy shorts (refs: `nobita.jpeg`, `nobita_2.jpeg`).
   - **Shizuka (`shizuka.tres`):** Twin low pigtails, pink dress/skirt + white collared/ruffled blouse, white socks, optional sketchbook idle prop (refs: `shizuka.jpg`, `shizuka_2.jpg`).
   - **Suneo (`suneo.tres`):** Spiky forward-swept black hair, green collared shirt/vest, shorts (refs: `suneo.webp`, `suneo_2.jpeg`).
   - **Gian (`gian.tres`):** Taller/stockier scale (`height_scale = 1.15`), jagged-bang buzz cut, bright orange t-shirt, dark shorts (refs: `gian.jpeg`, `open_lot.webp`).
   - Shared humanoid animation set: `idle`, `walk`, `run`, `sprint`, `jump`, `sit`, `bicycle_pedal`, `drive_steer`.
2. **`CharacterSwitcher` UI (`core/ui/CharacterSwitcher.gd`):**
   - Minimal selector inside the `Esc` pause overlay showing portrait/name cards for Nobita, Shizuka, Suneo, Gian.
   - Calls `CharacterManager.switch_character()` and verifies safe NPC/Player state handoff.

### 4.2 Stylized Anime Environment Shader (`Track B`)
- Create shared `assets/shaders/anime_lit.gdshader` (cel-stepped diffuse ramp, subtle rim light, distance fog integration, night emissive mask support for house windows and signage).

### 4.3 District Chunks: Residential & Recreation (`Track B`)
1. **Residential District (`world/chunks/residential/ResidentialChunk.tscn`):**
   - **Nobita's House:** Accurate two-story facade (`nobita_house.webp`), concrete block fence with diamond holes, wooden front door with frosted glass panel, **enterable interior** (genkan entryway, hallway, living room, stairs to Nobita's bedroom where player spawns on New Game).
   - **Shizuka's House** (`shizuka_house.webp`) and **Suneo's House** (`suneo_house.webp`) exteriors + perimeter gardens/walls.
   - Supporting neighborhood houses, narrow asphalt streets, concrete-lined drainage canal with small pedestrian bridges (`roads.jpg`, `roads_evening.jpg`), utility poles with sagging overhead catenary cables, streetlamps.
   - **Night Activation Listener:** Windows emit warm interior light and streetlights turn on at dusk (`nobita_house_at_night.jpeg`, `suneo_house_at_night.jpeg`).
2. **Recreation District (`world/chunks/recreation/RecreationChunk.tscn`):**
   - **Vacant Lot (Open Lot):** Fenced grassy lot with three stacked concrete pipes (`open_lot.webp`, `open_lot.jpg`, `open_lot2.webp`) — each pipe has `SeatInteractable` spots.
   - **Riverbank & Baseball Field:** Sloped grassy levee, concrete staircases, river water shader, distant steel truss bridge (`riverbank1.webp`, `riverbank2.webp`), dirt baseball diamond with backstop, dugout benches (`SeatInteractable`), and neighborhood park benches.

### 4.4 Bicycle & Vending Interactions (`Track A` / `Track C`)
1. **`BicycleController.gd` (`core/vehicles/Bicycle.gd`):**
   - Implements `Drivable.gd`: lean-into-turn visual tilt, pedal/coast physics, bell chime (`B` or `Space`), dismount to left/right cleanly.
   - Placed outside Nobita's House and around parks.
2. **`VendingMachineInteractable.gd`:**
   - Red Japanese drink vending machine (`gian_house_cum_store.webp` style) placed along Residential/Recreation corner.
   - Displays minimal drink selection popup (3–4 canned drinks), plays coin + clunk dispense SFX, adds item to minimal pocket inventory (`Tab`).

### 4.5 M2 Exit Verification
- New game wakes up inside Nobita's House, exits front door onto Residential street, switches among Nobita/Shizuka/Suneo/Gian, mounts bicycle, rides to Open Lot pipes to sit, rides along riverbank, buys drink from vending machine, and verifies dusk lighting & window glow.

---

## 5. Phase 3 (Milestone M3): Vehicles, Driving & Remaining Districts

**PRD Targets:** `FR-DRV-01`–`06`, `FR-INT-05`, `FR-INT-08`, School / Commercial / Transport Districts, Speedometer HUD.

### 5.1 Custom Vehicle Controller & Starter Fleet (`Track C`)
1. **`BaseVehicleController.gd` (`core/vehicles/BaseVehicleController.gd`):**
   - Built on `VehicleBody3D` + tuned `VehicleWheel3D` suspension (or custom raycast suspension for crisp arcade-sim feel without Godot wheel jitter).
   - **Right-Hand Drive (RHD)** seating offset and driver-side (right side) exit raycast check.
   - Speed-sensitive steering curve so tight suburban turns in Residential alleys feel manageable.
   - Parking brake lock when exited so parked cars stay stationary on slopes/riverbank ramps.
2. **4 Starter Motorized Classes (`core/vehicles/models/`):**
   - **Japanese Kei Car** (compact, nimble, ideal for narrow neighborhood lanes)
   - **Hatchback** (balanced everyday city car)
   - **Sedan** (smooth cruising, heavier feel)
   - **Van** (tall profile, softer suspension, slower acceleration)
3. **Driving Cameras & Speedometer UI:**
   - Chase cam + Hood/Dashboard cam (`V` key).
   - Minimal bottom-right Speedometer (`km/h`, `D / R / P` gear indicator) shown only while inside a motorized vehicle.
4. **Vehicle Spawner (`core/ui/VehicleMenu.gd`):**
   - Accessible from `Esc` overlay or parking lot signposts to spawn any of the 4 starter vehicles or Bicycle at nearest safe road/parking slot.

### 5.2 Left-Hand Road Network & Signals (`Track C`)
1. **Road Splines & Lane Graph (`world/road_network/`):**
   - Two-lane LHT road segments (left lane forward, right lane opposing) with `RoadAnchor` connectors across all 5 chunks.
   - **`TrafficLightController.gd`:** Synchronized 4-way and pedestrian crosswalk phases (`RED`, `YELLOW`, `GREEN`) with readable road signals (`FR-INT-08`).
   - **`LevelCrossingController.gd`:** Railway crossing (`fumikiri`) with flashing red lamps, warning chime, animated barrier gates lowering before train pass-through, and raising afterward.

### 5.3 Remaining Districts (`Track B`)
1. **School District (`world/chunks/school/SchoolChunk.tscn`):**
   - Multi-story tan elementary school with central clock tower (`school.webp`), front courtyard, crosswalk with guardrails, basketball court, dirt sports ground, and wooded **Mountain/Hill trail** rising behind the school (`mountain_behind_school_1.webp`, `mountain_behind_school_2.webp`, `mountain.jpg`, `mountain_at_night.jpeg`).
2. **Commercial District (`world/chunks/commercial/CommercialChunk.tscn`):**
   - **Convenience Store (Enterable):** Sliding automatic glass doors, aisles, snacks/drinks counter (`ShopInteractable`).
   - **Goda Shouten (Gian's Family Store):** Striped awning, sliding doors, red vending machine, adjacent wooden soba shop (`gian_house_cum_store.webp`).
   - **Shopping Street:** White tubular pedestrian guardrails, cafe/shop display windows (`market_roads.webp`), supermarket facade, street signs (`StreetSignInteractable`).
3. **Transport District (`world/chunks/transport/TransportChunk.tscn`):**
   - Local suburban railway station exterior & platform view, passing animated train along elevated/grade-level track, bus stops, coin parking lot (vehicle spawn point), and arterial road connectors.

### 5.4 M3 Exit Verification
- Seamless driving tour across all 5 connected districts (`WorldRoot.tscn`) on the left-hand side of the road in all 4 vehicle types, obeying/observing traffic lights and railway crossing gates, entering the Convenience Store, and switching cleanly between walking, cycling, and driving.

---

## 6. Phase 4 (Milestone M4): Living World — NPCs, Schedules, Weather, Audio & Polish

**PRD Targets:** `FR-NPC-01`–`04`, `FR-INT-07`, `FR-SIM-04`–`06`, `SaveManager`, Performance & QA.

### 6.1 Navigation & Ambient NPCs (`Track D`)
1. **World Navigation Mesh:**
   - Bake unified `NavigationRegion3D` sidewalk/crosswalk/park layers (separate from vehicle road splines).
2. **`NPCAgent.gd` (`core/npc/NPCAgent.gd`):**
   - `CharacterBody3D` + `NavigationAgent3D` with avoidance radius enabled.
   - Crosswalk awareness: queries nearest `TrafficLightController` / `LevelCrossingController` before stepping onto road crossings.
   - Proximity reaction: slows/turns head when player approaches; supports `[E] Talk` (`FR-INT-07`) displaying subtle bottom-center ambient speech subtitle (auto-fades, no blocking modal).
3. **Main Cast Autonomous Schedules (`core/npc/MainCastSchedule.gd`):**
   - Whenever any of **Nobita**, **Shizuka**, **Suneo**, or **Gian** is AI-controlled:
     - `07:30–08:30`: Leave home anchor -> walk toward School District.
     - `08:30–14:30`: Remain at School District grounds / campus.
     - `14:30–17:30`: Shizuka visits park/riverbank (with sketchbook); Gian & Suneo gather at Open Lot concrete pipes or riverside baseball field; Nobita wanders between Open Lot and Residential alleys.
     - `17:30–20:00`: Walk back toward respective home anchors (`Nobita's House`, `Shizuka's House`, `Suneo's House`, `Goda Shouten`).
4. **Ambient Pedestrians & AI Traffic (`Track D` + `Track C`):**
   - Archetype spawner: dog walkers, school students, cyclists, shopkeepers near *Goda Shouten* / market street.
   - `TrafficVehicleAI.gd`: follows LHT road graph waypoints, maintains safe following distance via forward raycast, stops at red traffic lights and lowered `fumikiri` gates.

### 6.2 Weather & Spatial Soundscape (`Track E`)
1. **Weather VFX (`world/environment/WeatherController.gd`):**
   - `Sunny`: Clear anime sky, crisp shadows, bright pastel palette.
   - `Cloudy` / `Overcast`: Increased procedural cloud density, softened shadow contrast.
   - `Rainy`: GPU particle rain volume following camera, puddle/wet-roughness parameter update on road/ground shader, darkened sky, rain audio crossfade.
2. **Spatial Audio (`world/environment/AudioZones/`):**
   - Time-driven ambient tracks: morning birdsong, afternoon cicadas, evening crickets, distant wind.
   - Positional `AudioStreamPlayer3D` emitters: train station announcements, crossing bells, vending machine hum, shop door chimes, river water rush, distant traffic hum.

### 6.3 Persistence & Debug QA Tools (`Track E`)
1. **`SaveManager.gd` (`user://save_data.json`):**
   ```json
   {
     "version": 1,
     "active_character_id": "nobita",
     "player": {
       "position": [0.0, 1.0, 0.0],
       "rotation_y": 0.0,
       "is_inside_building": false,
       "building_id": ""
     },
     "time": { "current_minutes": 510.0, "time_scale": 1.0 },
     "weather": "sunny",
     "inventory": ["canned_coffee", "melon_soda"],
     "vehicles": [
       { "type": "kei_car", "position": [14.2, 0.5, -8.0], "rotation_y": 1.57 }
     ]
   }
   ```
   - Safe restore guard: if saved inside a moving vehicle or unsupported geometry, snaps safely to nearest valid grounded/parked spawn point.
2. **Debug QA Overlay (`F3` in debug builds):**
   - Time-of-day slider, instant weather selector, district teleport buttons, character switcher shortcut, FPS/draw-call readout.
3. **Optimization Pass:**
   - Merge static district props via `MultiMeshInstance3D` (grass blades, utility pole insulators, fence segments).
   - Enable visibility range / HLOD on distant residential interiors and mountain props to sustain **60 FPS @ 1080p**.

---

## 7. Phase 5 (Milestone M5): Post-MVP Expansion Hooks

Designed as clean additive extensions onto M4 contracts:
- **Snow Weather & Seasonal Calendar (`FR-SIM-07`):** Global shader `season_index` (`0=Spring`, `1=Summer`, `2=Autumn`, `3=Winter`) swapping foliage palettes (cherry blossoms, autumn orange, winter bare/snow-dusted) and unlocking `snow` weather (`roads_evening.jpg` aesthetic).
- **Rideable Train Loop:** Add `Drivable`/`Passenger` seat anchors inside the Transport District train loop.
- **Additional Interiors:** Enterable Shizuka's House, Suneo's House, and *Goda Shouten* interior rooms using the same `BuildingDoorInteractable` pattern established in M2.

---

## 8. Verification & Acceptance Test Plan

### 8.1 Automated / CLI Checks (Run After Every Phase)
- **Script & Scene Integrity Check:**
  - `godot --headless --path . --quit` (verifies zero script parse errors, missing resources, or broken autoloads).
- **Unit Tests (GUT or lightweight GDScript test runner in `res://tests/`):**
  - `TimeManager` phase transitions across `00:00`–`23:59` wrap-around.
  - `SaveManager` JSON round-trip serialization & fallback recovery on missing/corrupt fields.
  - `CharacterManager` state handoff invariants (never zero or two active players simultaneously).

### 8.2 Manual Playtest Acceptance Matrix

| Check | Linked PRD IDs | Pass Condition |
| :--- | :--- | :--- |
| **Main Cast Visual & Switch Test** | `FR-CHR-01`–`03` | Spawn as Nobita; switch to Shizuka, Suneo, and Gian; verify proportions/outfits match `references/` and previous character becomes active NPC without teleport glitches. |
| **On-Foot & Bicycle Loop** | `FR-MOV-01`–`05` | Walk/sprint/jump on asphalt/grass/wood, toggle 1st/3rd person, enter Nobita's house, sit on Open Lot pipes, ride bicycle cleanly. |
| **LHT Driving & Traffic Rules** | `FR-DRV-01`–`06` | Drive Kei car, Hatchback, Sedan, and Van on left-hand lanes; exit from right-hand driver door; verify chase/hood cams and speedometer visibility; observe red lights and railway crossing gates. |
| **World Interactions** | `FR-INT-01`–`08` | Open/close doors, buy vending machine drink into inventory, shop at convenience store, inspect street sign, talk to Shizuka/Suneo/Gian. |
| **5-Minute Idle World Test** | `FR-NPC-01`–`04`, `FR-SIM-01`–`06` | Stand completely still in Commercial or Recreation District for 5 minutes: observe AI cars, pedestrians, main cast schedules, lighting progression, weather transition, and spatial audio at stable 60 FPS. |
