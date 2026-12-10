extends RefCounted
class_name PhysicsLayers

# Keep physical geometry and player bodies on separate bit layers.
# Areas that observe players must query PLAYER; movement/raycast geometry is WORLD.
const WORLD: int = 1 << 0
const PLAYER: int = 1 << 1
