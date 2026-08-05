extends Node2D
@onready var mud = $CanvasLayer/Mud
@onready var soil = $CanvasLayer/Soil
@onready var stone = $CanvasLayer/Stone
@export var block : Dictionary[String, BlockData]
@onready var ground = $Ground
@export var world_size: Vector2i = Vector2i(500,500)
@export var noise : FastNoiseLite


var broken_tiles_health: Dictionary
var inventory = {
	"soil" : 0,
	"mud" : 0,
	"stone" : 0	
}

func _ready() -> void:
	randomize()
	noise.seed = randi()
	generate_world()

func _input(event):
	if event is InputEventMouseButton and event.is_pressed():
		var tile_pos = get_snapped_position(get_global_mouse_position())
		
		if event.button_index == MOUSE_BUTTON_LEFT:
			var data = ground.get_cell_tile_data(tile_pos)
			var tile_name
			if data:
				tile_name = data.get_custom_data("tile_name")
				take_damage(tile_name,tile_pos)

func get_snapped_position(global_pos: Vector2)->Vector2i:
	var local_pos = ground.to_local(global_pos)
	var tile_pos = ground.local_to_map(local_pos)
	return tile_pos

func take_damage(tile_name : StringName, tile_pos : Vector2i, amount : float = 1):
	if tile_pos not in broken_tiles_health: 
		broken_tiles_health[tile_pos] = block[tile_name].health - amount
	else:
		broken_tiles_health[tile_pos] -= amount
	
	var difference = block[tile_name].health - broken_tiles_health[tile_pos] 
	var next_tile : Vector2i
	
	if difference >= block[tile_name].health: # If total damage exceeds health, remove tile
		ground.erase_cell(tile_pos)
		broken_tiles_health.erase(tile_pos)
		if tile_name in inventory:
			inventory[tile_name] += 1
		else:
			inventory[tile_name] = 1
	elif difference < block[tile_name].atlas_coords.size(): # If it doesn't, change the texture of the tile to the next one
		next_tile = block[tile_name].atlas_coords[difference]
		ground.set_cell(tile_pos , block[tile_name].source_id , next_tile)
		
func _physics_process(delta: float) -> void:
	soil.text = "Soil: " + str(inventory["soil"])
	mud.text = "Mud: " + str(inventory["mud"])
	stone.text = "Stone: " + str(inventory["stone"])

func set_tile(cell_pos: Vector2i, tile_name: String):
	if block.has(tile_name):
		ground.set_cell(cell_pos, block[tile_name].source_id, block[tile_name].atlas_coords[0])
		
func get_block_type(y : int):
	if y <= 20:
		return "soil"
	elif y<= 50 + 20:
		return "mud"
	else:
		return "stone"

func generate_world ():
	for x in range(world_size.x):
		for y in range(world_size.y):
			var pos = Vector2i(x,y)
			var block_pos = get_block_type(y)
			if tile_exist(noise.get_noise_2d(pos.x, pos.y)):
				set_tile(pos, block_pos)
			

func tile_exist(noise_amount, threshold = 0) -> bool:
	if noise_amount <= threshold:
		return false
	return true
