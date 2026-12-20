# Product Requirements Document (PRD): TOKYO DAYS

**Version:** 1.0  
**Date:** December 20, 2026  
**Source Concept:** [concept.md](file:///home/rishi/Coding/Doraemon-Game/concept.md)  
**Visual References:** [references/](file:///home/rishi/Coding/Doraemon-Game/references)

---

## 1. Executive Summary & Product Vision

**TOKYO DAYS** (*"A little world of endless possibilities — Explore. Wander. Drive. Live."*) is a third-person/first-person open-world exploration and life simulation game set in a fictionalized recreation of the iconic Japanese suburban neighborhood inspired by *Doraemon*.

Unlike objective-driven open-world games, TOKYO DAYS prioritizes **freedom, atmosphere, and presence**. There is no compulsory storyline, no mission checklist, and no forced progression loop. Players wake up in a lived-in suburban neighborhood as **Nobita**—with the freedom to switch among the four main neighborhood characters (**Nobita**, **Shizuka**, **Suneo**, and **Gian**)—and decide how to exist inside it: walking down narrow residential streets, buying a drink from a vending machine, riding a bicycle along the riverbank, driving a Japanese kei car under left-hand traffic rules, or sitting on a bench watching trains pass and streetlights flicker on at dusk.

### Core Design Philosophy
> **"The world should be interesting even when the player is doing absolutely nothing."**

### Product Goals
- Deliver a compact, high-detail, seamlessly navigable Japanese suburban neighborhood rather than a sparse, oversized city.
- Create responsive, tactile movement across walking, cycling, and driving.
- Simulate a living daily rhythm through dynamic time of day, weather, ambient audio, traffic, and scheduled NPC routines.
- Keep the interface ultra-minimal so the environment acts as the primary experience.
- Establish a clean modular architecture in **Godot 4 (GDScript)** so multiple developers or AI agents can implement independent systems cleanly.

### Non-Goals (Out of Scope for Initial Release)
- Combat, health bars, stamina punishment, or fail states.
- Forced quests, objective markers, minimap clutter, or XP/leveling systems.
- Full-scale Tokyo metropolis at launch (post-MVP expansion).
- Full interior modeling for every single building on the map.

---

## 2. Visual Direction & Reference Mapping

The visual aesthetic targets a **stylized 3D anime-inspired** look characterized by clean geometric silhouettes, warm pastel/watercolor sky gradients, soft cel-shaded or stylized PBR lighting, overhead utility lines, concrete block walls, and distinct day-to-night warmth.

All primary environment assets and lighting states should align with the [references/](file:///home/rishi/Coding/Doraemon-Game/references) directory:

### 2.1 Environment & Landmark References

| District / Landmark | Visual Characteristics from References | Reference Files |
| :--- | :--- | :--- |
| **Residential Houses** | Two-story suburban homes, tiled roofs, sliding wooden shutters, concrete block perimeter walls with diamond vents, frosted door panes, evening warm interior window glow | [nobita_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/nobita_house.webp), [nobita_house_at_night.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/nobita_house_at_night.jpeg), [shizuka_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/shizuka_house.webp), [suneo_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/suneo_house.webp), [suneo_house_at_night.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/suneo_house_at_night.jpeg) |
| **Neighborhood Streets & Canals** | Narrow asphalt lanes, concrete drainage canals with small pedestrian bridges, utility poles with overhead cables, dusk/snow atmosphere | [roads.jpg](file:///home/rishi/Coding/Doraemon-Game/references/roads.jpg), [roads_evening.jpg](file:///home/rishi/Coding/Doraemon-Game/references/roads_evening.jpg) |
| **Vacant Lot (Open Lot)** | Grassy neighborhood lot enclosed by concrete/wooden fencing with three stacked concrete drainage pipes | [open_lot.webp](file:///home/rishi/Coding/Doraemon-Game/references/open_lot.webp), [open_lot.jpg](file:///home/rishi/Coding/Doraemon-Game/references/open_lot.jpg), [open_lot2.webp](file:///home/rishi/Coding/Doraemon-Game/references/open_lot2.webp) |
| **School & Hill Backdrop** | Multi-story tan school building with central clock tower, crosswalk, guardrails, courtyard trees, wooded hill/mountain rising behind campus | [school.webp](file:///home/rishi/Coding/Doraemon-Game/references/school.webp), [mountain_behind_school_1.webp](file:///home/rishi/Coding/Doraemon-Game/references/mountain_behind_school_1.webp), [mountain_behind_school_2.webp](file:///home/rishi/Coding/Doraemon-Game/references/mountain_behind_school_2.webp), [mountain.jpg](file:///home/rishi/Coding/Doraemon-Game/references/mountain.jpg), [mountain_at_night.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/mountain_at_night.jpeg) |
| **Commercial & Market Streets** | Pedestrian shopping streets with white tubular guardrails, shop display windows, cafes, neighborhood general store (*Goda Shouten*) with striped awning, soba shop, red vending machine | [market_roads.webp](file:///home/rishi/Coding/Doraemon-Game/references/market_roads.webp), [gian_house_cum_store.webp](file:///home/rishi/Coding/Doraemon-Game/references/gian_house_cum_store.webp) |
| **Riverbank & Baseball Field** | Wide sloped grassy levee, concrete stairways, steel truss bridge in the distance, dirt baseball diamond with backstop and benches | [riverbank1.webp](file:///home/rishi/Coding/Doraemon-Game/references/riverbank1.webp), [riverbank2.webp](file:///home/rishi/Coding/Doraemon-Game/references/riverbank2.webp), [baseball_field_by_river].webp](file:///home/rishi/Coding/Doraemon-Game/references/baseball_field_by_river%5D.webp) |

### 2.2 Main Character References

| Character | Visual Characteristics from References | Reference Files |
| :--- | :--- | :--- |
| **Nobita** | Black bowl-cut hair, large round wire-rimmed glasses, yellow collared shirt (long- or short-sleeve with white collar), dark navy shorts | [nobita.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/nobita.jpeg), [nobita_2.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/nobita_2.jpeg) |
| **Shizuka** | Black hair in twin low pigtails, pink dress/skirt paired with white blouse or ruffled collar, white socks; often carries a spiral sketchbook | [shizuka.jpg](file:///home/rishi/Coding/Doraemon-Game/references/shizuka.jpg), [shizuka_2.jpg](file:///home/rishi/Coding/Doraemon-Game/references/shizuka_2.jpg) |
| **Suneo** | Distinct spiky forward-swept black hair, green shirt with white collar (or green vest over white collared shirt); sporty/baseball props | [suneo.webp](file:///home/rishi/Coding/Doraemon-Game/references/suneo.webp), [suneo_2.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/suneo_2.jpeg) |
| **Gian** | Taller/stockier build, short buzzed black hair with jagged bangs, signature bright orange t-shirt (solid or with horizontal chest band) and dark shorts | [gian.jpeg](file:///home/rishi/Coding/Doraemon-Game/references/gian.jpeg), [open_lot.webp](file:///home/rishi/Coding/Doraemon-Game/references/open_lot.webp), [market_roads.webp](file:///home/rishi/Coding/Doraemon-Game/references/market_roads.webp) |

---

## 3. Main Characters (Playable & Persistent Cast)

**Nobita**, **Shizuka**, **Suneo**, and **Gian** serve as the four core characters of TOKYO DAYS. The design supports a **dual playable/persistent-cast model**:

- **Default Player Character:** The player starts a new game waking up in **Nobita's House** as **Nobita**.
- **Playable Character Switching:** Players can switch freely between **Nobita**, **Shizuka**, **Suneo**, and **Gian** (via the minimal overlay menu or when starting a new session) without losing world state.
- **Persistent Neighborhood Presence:** Whichever three characters are **not** currently controlled by the player remain active in the world as **named main NPCs** with recognizable daily schedules, home anchors, and unique dialogue reactions.
- **Full Sandbox Freedom:** To honor the open-world life-sim vision in [concept.md](file:///home/rishi/Coding/Doraemon-Game/concept.md), all four playable characters have unrestricted access to walking, cycling, shopping, sitting, and driving all vehicle classes.

| Character | Home Anchor | Daytime & Evening Neighborhood Routine (When AI-Controlled) | Personality & Flavor Details |
| :--- | :--- | :--- | :--- |
| **Nobita** | Nobita's House ([nobita_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/nobita_house.webp)) | Morning walk toward School District; afternoon wandering between Residential alleys, Open Lot pipes, and Riverbank; returns home before dusk | Relaxed pace; casually naps/sits on Open Lot pipes or riverbank grass |
| **Shizuka** | Shizuka's House ([shizuka_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/shizuka_house.webp)) | Morning commute to School; afternoon sketching in the Recreation District (park bench / riverbank) or browsing Commercial cafes/shops; evening return home | Carries sketchbook idle prop when seated; friendly, observant greetings |
| **Suneo** | Suneo's House ([suneo_house.webp](file:///home/rishi/Coding/Doraemon-Game/references/suneo_house.webp)) | Walks or rides around Suneo's estate and Commercial District; afternoon baseball meetups by the river or Open Lot with Gian | Expressive idle gestures; hangs around shopping streets and sports grounds |
| **Gian** | *Goda Shouten* ([gian_house_cum_store.webp](file:///home/rishi/Coding/Doraemon-Game/references/gian_house_cum_store.webp)) | Helps outside/inside *Goda Shouten* in Commercial District; afternoon gatherings at the Open Lot pipes and riverside baseball field; evening stroll through market street | Distinct larger silhouette and stride; anchors neighborhood hangout spots |

---

## 4. World Design & Districts

Rather than building a sprawling city immediately, the initial playable world is a **compact, interconnected suburban map** divided into **modular environment chunks** across five distinct districts:

| District | Key Landmarks & Features | Atmosphere & Purpose | Priority |
| :--- | :--- | :--- | :--- |
| **1. Residential District** | **Nobita's House** (enterable starter home), **Shizuka's House**, **Suneo's House**, narrow alleys, gardens, concrete block walls, utility poles, canal footbridges, parked bicycles | Core hub where Nobita wakes up and where main cast residences anchor daily life | **P0 (MVP)** |
| **2. School District** | Elementary school exterior & courtyard, clock tower, crosswalk with guardrails, basketball courts, sports grounds, wooded hill/mountain path behind school | Nostalgic daytime anchor; morning/afternoon hub for Nobita, Shizuka, Suneo, Gian, and classmates | **P0 (MVP)** |
| **3. Commercial District** | Convenience store (enterable), **Gian's Family Store (*Goda Shouten*)**, supermarket facade, cafes/soba shops, interactive vending machines, guarded shopping street | Bustling daytime/evening activity, shopping interactions, neon/warm storefront glow at night | **P0 (MVP)** |
| **4. Recreation District** | Iconic Vacant Lot with three stacked concrete pipes, neighborhood park, sloped grassy riverbank, concrete stairs, riverside baseball diamond, steel bridge | Relaxing open sightlines, bench/pipe sitting spots, sunset views | **P0 (MVP)** |
| **5. Transport District** | Local railway station, automated railway level crossings, bus stops, small parking lots, connecting two-lane roads | Connects districts; provides vehicle spawning/parking and passing train spectacle | **P1 (MVP)** |

**Future World Expansion (Post-MVP):** Outlying Tokyo-inspired districts accessible via railway or highway bridges.

---

## 5. Functional Requirements

### 5.1 Character Roster, Switching & Persistent Cast

| ID | Requirement | Acceptance Criteria | Priority |
| :--- | :--- | :--- | :--- |
| **FR-CHR-01** | **Four Stylized Main Character Models** | Game includes rigged, animated 3D models for **Nobita**, **Shizuka**, **Suneo**, and **Gian** faithful to [references/](file:///home/rishi/Coding/Doraemon-Game/references) (including scale/proportion differences such as Gian's taller/stockier build). | **P0** |
| **FR-CHR-02** | **Playable Character Switching** | Player starts as Nobita by default and can switch active control among Nobita, Shizuka, Suneo, and Gian via the minimal pause/character menu without resetting world time, weather, or parked vehicles. | **P1** |
| **FR-CHR-03** | **Active-to-NPC Handoff** | When the player switches characters, the previously controlled character seamlessly transitions into an autonomous named NPC at their current location (or resumes their schedule), while the newly selected character takes player control. | **P1** |

### 5.2 Movement, Camera & Exploration (Player Controller)

| ID | Requirement | Acceptance Criteria | Priority |
| :--- | :--- | :--- | :--- |
| **FR-MOV-01** | **Locomotion States** | Player supports smooth Walk, Run, Sprint, and Jump with natural acceleration/deceleration and footstep audio synced to surface material (asphalt, grass, dirt, wood). | **P0** |
| **FR-MOV-02** | **Dual Camera Perspectives** | Player can toggle seamlessly between Third-Person (default, smooth orbit/follow with collision avoidance) and First-Person perspectives at any time while on foot. | **P0** |
| **FR-MOV-03** | **Building Entry & Exit** | Supported buildings (starting with **Nobita's House**, **Convenience Store**, and later Shizuka/Suneo/Goda Shouten interiors) allow entry via door interaction or seamless transition without breaking immersion. | **P0** |
| **FR-MOV-04** | **Traversal & Seating** | Player can traverse narrow alleys, stairs, park slopes, and accessible rooftops/hills, and can sit down on benches or the Open Lot concrete pipes and stand back up smoothly. | **P1** |
| **FR-MOV-05** | **Bicycle Riding** | Player can mount, pedal, coast, steer, brake, and dismount bicycles with dedicated cycling animation and camera follow. | **P0** |

### 5.3 Vehicles & Driving

Driving is a marquee gameplay pillar and must follow **Japanese left-hand traffic (LHT) conventions**.

| ID | Requirement | Acceptance Criteria | Priority |
| :--- | :--- | :--- | :--- |
| **FR-DRV-01** | **Starter Vehicle Roster** | Game includes at least 4 motorized vehicle classes (**Japanese Kei Car**, **Hatchback**, **Sedan**, **Van**) plus **Bicycles**, each with distinct dimensions, mass, and handling tuning. | **P0** |
| **FR-DRV-02** | **Vehicle Acquisition & Spawning** | Player can find parked vehicles in designated spots/parking lots, spawn owned/available vehicles via a minimal vehicle menu, or purchase vehicles (P1). | **P0** |
| **FR-DRV-03** | **Driving Controls & Physics** | Custom vehicle controller supports smooth acceleration, braking, reverse, handbrake/parking, and speed-sensitive steering tuned for narrow suburban roads and wider arterials. | **P0** |
| **FR-DRV-04** | **Enter, Exit & Park** | Player can enter/exit any unlocked/player vehicle from the driver side (right-hand drive layout) and park safely without physics jitter. | **P0** |
| **FR-DRV-05** | **Driving Camera Modes** | Player can cycle between at least two driving cameras (e.g., Third-Person Chase and First-Person Hood/Dashboard view). | **P1** |
| **FR-DRV-06** | **Road & Traffic Interactions** | Road network enforces left-hand lane geometry, intersections, working traffic signals, and level crossings; AI traffic cars yield/stop appropriately. | **P1** |

### 5.4 World Interactions

The world prioritizes meaningful, tactile interactions over superficial prompts.

| ID | Object / Target | Required Interaction Behavior | Priority |
| :--- | :--- | :--- | :--- |
| **FR-INT-01** | **Context Prompt System** | Looking at or approaching an interactive object within range displays a clean, minimal world/screen prompt showing the action label and input key. | **P0** |
| **FR-INT-02** | **Doors** | Open and close hinged or sliding doors (house entrance, room doors, shop doors) with animation and sound. | **P0** |
| **FR-INT-03** | **Vending Machines** | Select and purchase canned/bottled drinks with coin/dispense audio and item added to minimal inventory (or consumed). | **P0** |
| **FR-INT-04** | **Benches & Concrete Pipes** | Sit down, shift camera to a relaxed viewing angle, and exit seating with movement/interact input. | **P0** |
| **FR-INT-05** | **Shops** | Enter supported shops (convenience store / general store) and browse/purchase basic items (snacks, drinks, small items). | **P1** |
| **FR-INT-06** | **Cars & Bicycles** | Enter/mount and exit/dismount cleanly with state handoff between character and vehicle controllers. | **P0** |
| **FR-INT-07** | **NPCs & Main Cast** | Initiate brief contextual greetings or ambient dialogue lines; named main characters (Nobita, Shizuka, Suneo, Gian) display character-specific lines depending on time/location; all NPCs react (turn, pause, step aside) when approached or nearly bumped. | **P1** |
| **FR-INT-08** | **Street Signs & Traffic Lights** | Inspect street signs/maps for readable neighborhood names; traffic lights cycle deterministically and control vehicle/pedestrian flow. | **P1** |

### 5.5 NPCs & Ambient Life

| ID | Requirement | Acceptance Criteria | Priority |
| :--- | :--- | :--- | :--- |
| **FR-NPC-01** | **Main Cast & Ambient Population** | World features the non-controlled main characters (**Nobita**, **Shizuka**, **Suneo**, **Gian**) alongside diverse ambient neighborhood archetypes: pedestrians, dog walkers, school students, cyclists, shopkeepers, and road drivers. | **P1** |
| **FR-NPC-02** | **Navigation & Obstacle Avoidance** | NPCs traverse sidewalks, crosswalks, and paths using Godot `NavigationAgent3D`, waiting at red pedestrian crossings and avoiding the player and vehicles. | **P1** |
| **FR-NPC-03** | **Time-Based Daily Schedules** | Both ambient NPCs and the named main cast follow time-of-day routines (morning commute to school, afternoon hangouts at the Open Lot pipes, *Goda Shouten*, and riverbank baseball field, evening walk home). | **P1** |
| **FR-NPC-04** | **Ambient Traffic** | AI vehicles circulate along main and secondary roads in the left lane, obeying traffic lights and railway crossing gates. | **P1** |

---

## 6. Living World Simulation

### 6.1 Time System
- **FR-SIM-01 (Time Progression):** Continuous, configurable in-game clock dividing the day into **Morning**, **Afternoon**, **Evening (Golden Hour/Dusk)**, and **Night**.
- **FR-SIM-02 (Dynamic Lighting):** Directional sun/moon arc casts real-time dynamic shadows; sky dome and fog shift smoothly across dawn, midday, warm anime sunset, and cool night.
- **FR-SIM-03 (Night Activation):** Streetlights, vending machines, shop signs, and residential building windows automatically illuminate at dusk and turn off at dawn.

### 6.2 Weather System
- **FR-SIM-04 (Weather States):** Supports dynamic or selectable transitions across **Sunny**, **Cloudy**, **Overcast**, and **Rainy** (MVP), with **Snow** planned for Post-MVP.
- **FR-SIM-05 (Environmental Response):** Rain introduces sky darkening, rain particle/screen-space effects, wet road specular reflections, and muffled/pattering audio.

### 6.3 Ambient Audio & World Life
- **FR-SIM-06 (Spatial Soundscape):** 3D spatialized audio sources for:
  - Passing road vehicles and distant train rumble/crossing bells (`fumikiri`)
  - Station announcements in the Transport District
  - Birds (morning/day) and cicadas/crickets (afternoon/evening)
  - Wind rustling through trees and utility wires
  - Rain impact on roofs/pavement
  - Vending machine hum and shop entrance chimes
  - Muffled distant neighborhood chatter

### 6.4 Calendar & Seasons (Future / Post-MVP)
- **FR-SIM-07:** Multi-season calendar modifying foliage, lighting palettes, and weather probabilities across **Spring** (cherry blossoms), **Summer** (vivid greens, cicadas), **Autumn** (warm foliage), and **Winter** (crisp air, snowfall).

---

## 7. User Interface (UI) & HUD

The UI must preserve maximum screen clarity and immersion—**no giant quest markers, no minimap clutter, and no intrusive popups**.

| Element | Behavior & Placement | Visibility Rule | Priority |
| :--- | :--- | :--- | :--- |
| **In-Game Clock** | Small, clean digital/analog time indicator (e.g., top-right corner) showing time and current weather icon. | Always visible (toggleable in settings) | **P0** |
| **Location Indicator** | Subtle transient text (e.g., *"Residential District"*, *"Riverbank"*) fading in gently on district entry and fading out. | Appears briefly on zone change | **P0** |
| **Interaction Prompt** | Compact contextual badge near center reticle or world anchor (e.g., `[E] Sit`, `[E] Open Door`, `[E] Drive`). | Only when targeting/near valid interactable | **P0** |
| **Vehicle Speedometer** | Clean minimal speed readout (km/h) and gear/park indicator in bottom-right corner. | Only while inside/driving a motorized vehicle | **P0** |
| **Pause / Settings, Character & Inventory** | Lightweight overlay for graphics/audio/time controls, switching between **Nobita / Shizuka / Suneo / Gian**, vehicle spawn/garage list, and small pocket inventory (drinks/snacks). | Opened via `Esc` / `Tab` | **P0** |

---

## 8. Technical Architecture & Multi-Agent Foundation

Per [concept.md](file:///home/rishi/Coding/Doraemon-Game/concept.md), establishing a strict, decoupled technical foundation upfront is critical so multiple agents can generate districts, vehicles, NPCs, and props in parallel without merge conflicts or tight coupling.

### 8.1 Technology Stack
- **Engine:** Godot 4.x (Forward+ or Compatibility renderer depending on stylized shader pipeline)
- **Language:** GDScript (strict static typing enforced across all scripts)
- **Rendering:** 3D stylized anime-inspired shading (custom toon/stylized spatial shaders, outline/rim lighting options, sky shader)
- **Physics:** Godot Physics 3D
- **Pathfinding:** Godot `NavigationServer3D` / `NavigationAgent3D`
- **Audio:** Godot `AudioStreamPlayer3D` with dedicated audio buses (`Master`, `Ambience`, `SFX`, `Vehicles`, `UI`)
- **Persistence:** JSON-based save file (`user://save_data.json`) storing `active_character_id`, player transform, main-cast states, time of day, weather state, inventory, and owned/parked vehicles.

### 8.2 Modular Project Structure

```text
res://
├── autoload/                  # Global singletons & event buses (strict contracts)
│   ├── GameEvents.gd          # Signal bus (time_changed, weather_changed, character_switched, etc.)
│   ├── CharacterManager.gd    # Registry & player/NPC handoff for Nobita, Shizuka, Suneo, Gian
│   ├── TimeManager.gd         # Clock, day phase, sun/moon curve evaluation
│   ├── WeatherManager.gd      # Weather state machine & transitions
│   └── SaveManager.gd         # JSON serialization / deserialization
├── core/
│   ├── characters/            # CharacterData resources, stylized rigs & animations (Nobita, Shizuka, Suneo, Gian)
│   ├── player/                # PlayerCharacter3D, CameraRig (1st/3rd person), InteractionRay
│   ├── interaction/           # Interactable interface/component (Doors, Benches, Vending, Shops)
│   ├── vehicles/              # BaseVehicleController, KeiCar, Hatchback, Sedan, Van, Bicycle
│   ├── npc/                   # NPCAgent, MainCastSchedule, ScheduleComponent, PedestrianSpawner, TrafficVehicle
│   └── ui/                    # MinimalHUD, Speedometer, PauseSettings, CharacterSwitcher, InventoryModal
├── world/
│   ├── WorldRoot.tscn         # Master world scene + chunk streaming / LOD manager
│   ├── chunks/                # Modular district scenes built independently per chunk
│   │   ├── residential/
│   │   ├── school/
│   │   ├── commercial/
│   │   ├── recreation/
│   │   └── transport/
│   ├── road_network/          # Left-hand traffic spline/graph nodes, signals, level crossings
│   └── environment/           # Sky, lighting rig, weather particles, ambient audio zones
└── assets/                    # Stylized 3D models, textures, shaders, audio, fonts
```

### 8.3 Key Architectural Contracts (For Parallel Development)
1. **Event-Driven Simulation (`GameEvents`):** District props (streetlights, house windows, NPC schedules) subscribe to `TimeManager` and `WeatherManager` signals rather than polling global state.
2. **Unified Character Rig & Controller (`CharacterManager`):** Player and named main NPCs share a common `CharacterData` resource and humanoid animation/skeleton interface (`nobita`, `shizuka`, `suneo`, `gian`), allowing `CharacterManager` to swap player control cleanly without duplicating movement or vehicle-mounting logic.
3. **Component-Based Interaction (`Interactable`):** Any prop becomes interactive by attaching a standardized `Interactable` node/interface exposing `get_prompt() -> String` and `interact(actor: Node3D) -> void`.
4. **Chunk Coordinate Standards:** Every modular chunk aligns to a fixed grid origin and exposes standardized road-connection sockets (`RoadAnchor`) so districts snap together cleanly.
5. **Shared Vehicle Interface:** Player controller interacts with cars and bicycles through a unified `Mountable` / `Drivable` interface so camera, HUD speedometer, and input routing switch deterministically.

---

## 9. Phased Roadmap & Milestones

| Milestone | Scope & Deliverables | Exit Criteria |
| :--- | :--- | :--- |
| **M1: Core Foundation** | Godot 4 project skeleton, `GameEvents`, `TimeManager` + sky/lighting cycle, `PlayerCharacter3D` (walk/run/sprint/jump + 1st/3rd person camera) with **Nobita** starter rig, `Interactable` base system, minimal HUD clock & prompts. | Player can walk around a greybox test block as Nobita, toggle camera perspectives, see sun/lighting transition through 24 hours, and interact with a test door and bench. |
| **M2: Residential & Recreation Vertical Slice** | Stylized Residential + Recreation chunks (**Nobita's, Shizuka's & Suneo's houses**, neighborhood streets/canal bridge, Open Lot with concrete pipes, riverbank & baseball field), **Shizuka, Suneo & Gian** character models + character switching, bicycle riding, vending machine & sitting interactions. | World looks cohesive against `references/`; player can wake up in Nobita's house, switch between Nobita, Shizuka, Suneo, and Gian, ride a bicycle to the riverbank/open lot, buy a drink, and watch dusk turn into lit night. |
| **M3: Vehicles, Driving & Remaining Districts** | Custom left-hand-traffic vehicle controller + 4 vehicle types (Kei, Hatchback, Sedan, Van), School, Commercial (convenience store + **Goda Shouten**), and Transport (station + level crossing) chunks, speedometer HUD. | Player can seamlessly switch between walking, cycling, and driving across all 5 connected districts following left-hand road rules. |
| **M4: Living World & Polish** | `NavigationAgent3D` NPCs & **main cast daily schedules** (Nobita, Shizuka, Suneo, Gian routines + greetings), ambient AI road traffic & traffic lights, Weather System (Sunny/Cloudy/Overcast/Rainy), full spatial ambient audio, JSON Save/Load, performance pass. | Standing still in any district for 5 minutes reveals main cast & ambient pedestrians following routines, passing cars, ambient soundscapes, and dynamic weather/lighting shifts at a stable framerate. |
| **M5: Post-MVP Expansion** | Snow weather, 4-season calendar (cherry blossoms, autumn leaves), rideable trains, additional enterable buildings (Shizuka/Suneo/Goda Shouten interiors), expanded Tokyo wards. | Seasonal and transit expansions layered cleanly onto existing chunk/event architecture. |

---

## 10. Non-Functional Requirements & Quality Targets

- **Performance:** Maintain **60 FPS** at 1080p on mid-range desktop hardware across all 5 connected districts using chunk culling/LODs and lightweight stylized shaders.
- **Controls & Input:** Full keyboard + mouse support with clean gamepad support (especially smooth analog steering/throttle for driving).
- **Save Reliability:** JSON save system preserves state cleanly without corrupting player placement inside vehicles or buildings (always restore safely to last valid grounded/parked state if needed).
- **Testability:** Include a lightweight developer/debug shortcut menu (toggleable in debug builds) to scrub time of day, switch weather states, and teleport between districts for rapid QA verification.
