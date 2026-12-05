extends Node2D
## Livello: mappa a tile (terreno + ostacoli) ed entità ordinate per profondità.
## Limita la telecamera del giocatore ai bordi della mappa.

@onready var ground: TileMapLayer = $Ground


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var cells := ground.get_used_rect()
	var tile := ground.tile_set.tile_size
	player.set_camera_limits(Rect2i(cells.position * tile, cells.size * tile))
