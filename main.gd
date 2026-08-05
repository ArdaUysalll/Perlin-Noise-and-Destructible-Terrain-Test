extends Node2D
@onready var mud = $CanvasLayer/Mud
@onready var soil = $CanvasLayer/Soil
@onready var stone = $CanvasLayer/Stone
@export var block : Dictionary[String, BlockData]
@onready var ground = $Ground
@export var world_size: Vector2i = Vector2i(500,500)
@export var noise : FastNoiseLite

var ore_spawns : Array[Ores]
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
	get_ores()
	generate_ores()



var dynamite_scene = preload("res://dynamite.tscn")
var bomb_in_scene = false
func _input(event):
	if event is InputEventMouseButton and event.is_pressed():
			# Checks if player left-clicks the mouse
		if  bomb_in_scene == false :
			var new_bomb = dynamite_scene.instantiate()
			new_bomb.global_position = get_global_mouse_position()
			bomb_in_scene = true
			add_child(new_bomb)
			new_bomb.tree_exited.connect(_on_child_destroyed)

func get_snapped_position(global_pos: Vector2)->Vector2i: #This turns the location of the tile that the mouse is currently on into tile_pos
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
		
func _physics_process(delta: float) -> void: #This is just the inventory UI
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
	
func get_ores():
	for tile in block.values():
		if is_instance_of(tile, Ores):
			ore_spawns.append(tile)
	print(ore_spawns)
	
func place_ore_lump(start_pos: Vector2i, ore_type: String): #Also called the "Flood Fill Algorithm"
	var size = randi_range(1,9)
	var to_process = [start_pos]
	var processed = {}
	
	while to_process.size() >  0 and size > 0:
		var pos = to_process.pop_front()
		
		if processed.has(pos) or ground.get_cell_source_id(pos) == -1:
			continue
			
		set_tile(pos, ore_type)
		processed[pos] = true
		size -= 1
		
		to_process.append(pos + Vector2i(1,0))
		to_process.append(pos + Vector2i(-1,0))
		to_process.append(pos + Vector2i(0,1))
		to_process.append(pos + Vector2i(0,-1))
		
func generate_ores():
	for x in range(world_size.x):
		for y in range(world_size.y):
			var pos =  Vector2i(x,y)
			if ground.get_cell_source_id(pos) == -1: #If empty, pass
				continue
			for ore in ore_spawns:
				if ore.min_depth <= y and y <= ore.max_depth and randf() < ore.chance:
					place_ore_lump(pos, ore.tile_name)

func _on_child_destroyed():
	bomb_in_scene = false
