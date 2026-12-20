Game Concept: TOKYO DAYS
Open-world simulator
Exploration
Life simulation

TOKYO DAYS
A little world of endless possibilities.

Explore. Wander. Drive. Live.

1. The vision
TOKYO DAYS is a third-person open-world exploration and life simulation game set in a fictionalised recreation of the Tokyo neighbourhood depicted in Doraemon.

The game revolves around freedom rather than objectives.

You are placed inside a living, breathing Japanese suburban neighbourhood. There is no compulsory storyline, no mission checklist, and no predefined way to spend your time.

You can wake up, leave your house, walk down familiar residential streets, visit a convenience store, take a train, drive a car, explore the city, or simply sit in a park and watch the world go by.

The central philosophy:

The world should be interesting even when the player is doing absolutely nothing.
2. The world



The initial world should be based on the recognisable geography and visual language of Nobita's neighbourhood.

Rather than recreating all of Tokyo immediately, start with a compact but detailed open world.
Proposed districts


1. Residential District

The heart of the game. Houses, narrow roads, gardens, telephone poles, bicycles, neighbourhood intersections and familiar-looking suburban architecture.




2. School District

School buildings, playgrounds, basketball courts, sports grounds and surrounding streets.




3. Commercial District

Convenience stores, supermarkets, restaurants, vending machines, small shops and shopping streets.




4. Recreation District

Parks, open fields, riverbanks, bridges, playgrounds and places to relax.




5. Transport District

Railway stations, level crossings, bus stops, parking lots and roads connecting different areas.



Eventually, the world can expand beyond the neighbourhood into a larger Tokyo-inspired environment.
3. Core gameplay
The game should have several interconnected systems.
A. Movement and exploration




13






Players should be able to:
- Walk, run and sprint.
- Jump and interact with the environment.
- Enter and exit buildings where supported.
- Ride bicycles.
- Explore alleys, parks and rooftops where accessible.
- Sit on benches and interact with certain environmental objects.
- Switch between first-person and third-person camera perspectives.
Movement should feel smooth, responsive and natural.
B. Vehicles and driving




12






One of the major gameplay features should be driving.

Players should be able to:
- Find, purchase or spawn vehicles.
- Enter and exit vehicles.
- Drive around the neighbourhood.
- Accelerate, brake, reverse and steer.
- Park vehicles.
- Use different camera perspectives.
- Experience traffic and road interactions.
Start with a handful of vehicles:
- Japanese kei cars.
- Hatchbacks.
- Sedans.
- Vans.
- Bicycles.
Driving should follow Japanese left-hand traffic conventions.
C. Interactions
The world should not feel like a collection of static buildings.

Players should be able to interact with:
Object	Interaction
Doors	Open and close
Cars	Enter, exit, drive
Benches	Sit
Vending machines	Purchase drinks
Shops	Enter and browse
Bicycles	Mount and ride
Traffic lights	Observe road signals
NPCs	Talk or interact
Street signs	Inspect
Not every building needs to be enterable initially. Prioritise meaningful interactions over superficial interact buttons.
D. NPCs and ambient life




16






The world should have NPCs going about their daily routines.

Examples:
- Residents walking their dogs.
- Students returning from school.
- People riding bicycles.
- Shopkeepers operating stores.
- Pedestrians waiting at crossings.
- Cars travelling along roads.
NPCs should have simple schedules, movement patterns and reactions to the player.

Eventually, implement a day/night schedule where NPC behaviour changes according to the time.
4. The living world simulation
This is where the game gets interesting.




12






The environment should continuously evolve.

Time system
- Morning, afternoon, evening and night.
- A functioning clock.
- Changing sunlight and shadows.
- Streetlights turning on at night.
Weather system
- Sunny.
- Cloudy.
- Rainy.
- Overcast.
- Eventually snow.
Ambient systems
- Passing vehicles.
- Birds and insects.
- Wind and rustling trees.
- Train announcements.
- Distant conversations.
- Rain sounds.
- Shop and vending machine ambience.
Calendar system (future feature)
- Different seasons.
- Seasonal environmental changes.
- Cherry blossom season.
- Summer atmosphere.
- Autumn foliage.
- Winter scenery.
The objective is to make the environment feel like a place rather than a level.
5. Player interface
Keep the UI minimal. This is an immersion-first game.




6






Suggested interface:
- Small clock displaying in-game time.
- Minimal location indicator.
- Interaction prompts when near objects.
- Vehicle speedometer while driving.
- Small settings and inventory interface.
No giant quest markers or cluttered HUD.
6. Technical direction
Since you're planning to vibecode this with multiple agents, I would strongly recommend establishing the technical foundation before letting agents independently generate different parts of the game.

My suggested direction:
Component	Initial approach
Engine	Godot 4
Language	GDScript
Rendering	3D, stylised anime-inspired
Physics	Godot physics
World	Modular environment chunks
NPCs	NavigationAgent3D
Vehicles	Custom vehicle controller
Audio	Spatial audio
Save system	JSON-based initially
Godot is a good candidate for a lightweight, modular prototype. Unity is also viable if your agents are considerably better at generating Unity/C# projects.

I would avoid starting with a massive world. A small, polished neighbourhood is a much better first milestone.



7. there is a reference folder, containing screenshots and images from the neighbourhood of the anime, it will be used as reference