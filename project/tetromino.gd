extends Node2D

var tile_id: int


func setup(shape_data: Array, piece_texture: Texture2D, map_id: int, size: int):
	tile_id = map_id
	
	# Get the children
	var blocks = []
	for child in get_children():
		if child is Sprite2D:
			blocks.append(child)
			
	for i in range(blocks.size()):
		# Set local position of each block
		blocks[i].position = Vector2(shape_data[i].x * size, shape_data[i].y * size)
		
		# Pick color
		blocks[i].texture = piece_texture
		


func move(new_world_pos: Vector2):
	position = new_world_pos
