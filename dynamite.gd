extends Node2D

@export var explosion_radius: float = 65.0 

var tilemap_layer: TileMapLayer
var main_game_node: Node # Reference to your main world script

@onready var timer: Timer = $Timer
@onready var cam_dynamite = $DynamiteCam
@onready var explosion = $Explosion
@onready var sprite = $CollisionShape2D/Sprite2D
@onready var body = $"."


func _ready() -> void:
	main_game_node = get_tree().current_scene 
	tilemap_layer = main_game_node.ground #Calls the ground variable from the main script
	timer.timeout.connect(_on_timer_timeout)#Tell the timer to run ontimertimeout once the timer runs out
	cam_dynamite.make_current()
	

func _on_timer_timeout() -> void:
	explosion.play("default")
	sprite.visible = false
	body.set_deferred("freeze", true) 
	explode()

func explode() -> void:
	if not tilemap_layer or not main_game_node: #Explodes the bomb and does nothing if it cannot find tilemap
		await explosion.animation_finished
		queue_free()
		return

	var center_pos: Vector2 = global_position #Finds the global position of the bomb's landing place
	var tile_size: Vector2i = tilemap_layer.tile_set.tile_size #Sets the size of the tiles to the size of the tiles in the layermap
	
	var radius_in_tiles: int = ceil(explosion_radius / tile_size.x) 
	var center_map_pos: Vector2i = tilemap_layer.local_to_map(tilemap_layer.to_local(center_pos)) #Convert the coords given in global position into the actual grid it is in and assigns a tile to the bomb
	
	for x in range(-radius_in_tiles, radius_in_tiles + 1):
		for y in range(-radius_in_tiles, radius_in_tiles + 1):
			var target_tile: Vector2i = center_map_pos + Vector2i(x, y)
			var tile_global_pos: Vector2 = tilemap_layer.to_global(tilemap_layer.map_to_local(target_tile))
			
			if center_pos.distance_to(tile_global_pos) <= explosion_radius:
				var data = tilemap_layer.get_cell_tile_data(target_tile)
				if data:
					var tile_name = data.get_custom_data("tile_name")
					if tile_name and main_game_node.has_method("take_damage"):
						var dist = center_pos.distance_to(tile_global_pos)
						var damage_amount = 1.0
						
						if dist <= explosion_radius * 0.60:
							damage_amount = 3.0
						elif dist <= explosion_radius * 0.40:
							damage_amount = 2.0
						else:
							damage_amount = 1.0
							
						main_game_node.take_damage(tile_name, target_tile, damage_amount)
						
	await explosion.animation_finished
	queue_free()
