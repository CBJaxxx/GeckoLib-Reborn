This procedure runs every time an animation of this entity passes a sound, particle or instruction keyframe.

Text dependencies:

* **type**: `sound`, `particle` or `instruction`
* **effect**: the sound or particle name from the keyframe, or the text of the instruction
* **locator**: the locator of the keyframe, empty if it has none. Sound and instruction keyframes only have one on NeoForge 26.x.

The procedure runs on the client, and only for entities that are on the screen of a player. Use it for sounds, particles and other effects. It cannot deal damage or change the world.

Particle keyframes with the name of a registered particle still spawn that particle on their own.