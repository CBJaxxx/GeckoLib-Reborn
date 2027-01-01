# GeckoLib Reborn Plugin for MCreator 2026.3

Adds GeckoLib animated block/item/entity/armor elements for:

| Generator | GeckoLib | Asset layout |
|-----------|----------|--------------|
| **Forge 1.20.1** | **4.8.4** | `geo/` + `animations/` |
| **NeoForge 1.21.1** | **4.9.2** | `geo/` + `animations/` |
| **NeoForge 26.3** | **5.5.7** | `geckolib/models/` + `geckolib/animations/` |


## Requirements

- **MCreator 2026.3** (supported version id `2026003`)
- Java **25** (MCreator-bundled JBR works for building the plugin)
- For **Forge 1.20.1** workspaces, also install [Spectrall's Forge 1.20.1 generator](https://github.com/Spectrall368/Generator-Forge-1.20.1) **V1.8** (MCreator 2026.3 has no built-in Forge generator)

## Install

1. Build: `gradlew jar` (sets `org.gradle.java.home` to MCreator’s JDK)
2. Copy `build/libs/GeckoLib_Reborn_Plugin.zip` into `.mcreator/plugins/`
3. For Forge 1.20.1, also copy Spectrall's generator zip into `.mcreator/plugins/`
4. Restart MCreator
5. Enable the **GeckoLib** API in workspace settings

## Changes in 7.6.0

New procedure blocks in the GeckoLib category, on every generator:

- **Dye color of an item** as text (`#RRGGBB`), and **is an item dyed or a dye**.
- **Entity with a UUID** within a radius of a position, on the client and the server.
- **Camera type**, **is this the player on this client** and **skin type of a player** (`default` or `slim`). These know the answer on the client only. On a server they are safe to run and return false, or `null` as text for the skin type.

## Changes in 7.5.0

All of these are for animated entities, on every generator:

- Held items: name the bones for the right and left hand on the **Animations** page and the entity shows what it holds there, at a scale you choose (a number or a procedure).
- Two more built-in animations: **swim forward** and **sneak walk**, for moving in water and moving while sneaking.
- **On animation keyframe**: a procedure that runs at every sound, particle and instruction keyframe, with the texts `type`, `effect` and `locator`. It runs on the client.
- **Head movement condition**: a procedure that decides when the head follows the look direction.
- New procedure block to show or hide bones, with or without what is attached to them. Everyone sees the change and it is saved with the entity.
- A visual scale procedure that uses the entity compiles on NeoForge.

## Changes in 7.4.2

- Ores, plants and other features of your mod generate in the world again (#54, #57). The plugin replaced one of MCreator's own files with an empty result.
- Procedure animations of animated entities are no longer lost or cut short: a looping animation comes back after another one interrupted it, and a one-shot plays over an animation that is set every tick (#55, #58).
- Attack animations play once for every attack (#56).
- Player arms in first person follow hands that are animated in a nested group, and no longer sit in the wrong place on NeoForge 26.3 (#59).
- Animated entities can have their own spawn egg texture.
- Mods with GeckoLib enabled compile again when they also contain boats, skyboxes, blocks with Java model animations, or animated blocks with energy or fluid storage.
- Dedicated servers start again with animated items that change the arm pose, and on NeoForge 26.3 the game itself starts again with them.
- Animated blocks: the tint option now colors the block and its item, special information shows its text, and emissive rendering, enchantment power and special information compile on NeoForge 26.3.
- Animated items: the glowing effect works without a condition, and a deleted condition procedure no longer stops the item from generating.
- NeoForge 26.3: entities based on Wolf, Cow, Pig, Chicken, Horse and Ocelot, solid bounding boxes, "fully equipped" armor and armor animation states work.
- Entities based on Horse can spawn on Forge 1.20.1 and can have an inventory on NeoForge 1.21.1.
- NeoForge 26.3 replaces NeoForge 26.1.2, following MCreator 2026.3. For 26.1.2, use the plugin version for MCreator 2026.2.

## Custom animation controllers

Animated entities can define extra animation controllers on the **Animations** page,
next to the built-in `movement`, `attacking` and `procedure` ones. Each row is a
controller name, an *Additive* flag, and an optional per-controller transition-ticks
override (unchecked inherits the entity's value). The play/stop/get animation blocks
take a controller name; left at the default `procedure` they behave as before.

On the **26.3** generator an additive controller is registered with GeckoLib 5's
`additiveAnimations()`, so its keyframes are offsets from the base pose — an attack
authored from the rest pose plays correctly over a held stance and settles back into
it. GeckoLib 4.9.2 has no such API, so on **1.21.1** the flag only controls layering
order. Additive controllers are registered after the built-in ones, since a
non-additive controller assigns and would discard the accumulated offset.

Controller names must be identifiers and may not collide with `movement`, `attacking`
or `procedure` (case-insensitive). Invalid and duplicate rows are filtered in
`AnimatedEntity#getValidControllers` rather than emitted, so a half-filled row cannot
produce a workspace that fails to compile.

## Checks

```bash
./tools/validate-templates.sh        # FreeMarker syntax of every .ftl
./tools/test-procedure-animations.sh # simulates which procedure animation plays when
./tools/test-controller-codegen.sh   # renders the real registerControllers and
                                     # predicate blocks and asserts their output
```

`test-controller-codegen.sh` needs compiled classes; `./build-plugin.sh` produces them
without a Gradle download by compiling against `libs/mcreator-api.jar`, which
`./regen-api-jar.sh` rebuilds from the installed MCreator.

## Developing against MCreator source

```properties
# gradle.properties
mcreator_path=C:/Users/YourUserHere/IdeaProjects/MCreator
org.gradle.java.home=C:/Program Files/Pylo/MCreator/jdk
```

Checkout the MCreator 2026.3 release tag at that path.
