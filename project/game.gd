extends Node2D	
@export var tetromino_scene : PackedScene # We export the tetromino scene
var current_piece = null

@onready var background = $Background
@onready var tile_map = $Background/TileMapLayer
@onready var spawn_point = $Background/SpawnPoint
@onready var camera = $Camera2D

var lines := 0
var format_lines = "%d"

# Constants
const COLS = 10
const ROWS = 20
const CELL_SIZE = 32 # size of tile in pixels
const BOARD_OFFSET = Vector2(800,220)

var tex_blue = preload("res://assets/Blue_block.png")
var tex_cyan = preload("res://assets/Cyan_block.png")
var tex_green = preload("res://assets/Green_block.png")
var tex_orange = preload("res://assets/Orange_block.png")
var tex_purple = preload("res://assets/Purple_block.png")
var tex_red = preload("res://assets/Red_block.png")
var tex_yellow = preload("res://assets/Yellow_block.png")


# 'color' is Vector2i coordinate of that color in TileSet Atlas
var TETROMINO_TYPES = {
	"I": {
		"shape": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"texture": tex_blue,
		"tile_id": 0
	},
	"O": {
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"texture": tex_cyan,
		"tile_id": 1
	},
	"T": {
		"shape": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)],
		"texture": tex_green,
		"tile_id": 2
	},
	"J": {
		"shape": [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
		"texture": tex_orange,
		"tile_id": 3
	},
	"L": {
		"shape": [Vector2i(1, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
		"texture": tex_purple,
		"tile_id": 4
	},
	"S": {
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1)],
		"texture": tex_red,
		"tile_id": 5
	},
	"Z": {
		"shape": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"texture": tex_yellow,
		"tile_id": 6
	}
}

# Holds data for the grid
var grid = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	tile_map.position = BOARD_OFFSET
	spawn_point.position = BOARD_OFFSET + Vector2((COLS / 2) * (CELL_SIZE), CELL_SIZE)
	
	# Initialize grid
	for y in range(ROWS):
		var row = []
		for x in range(COLS):
			row.append(0)
		grid.append(row)
	
	var board_center = BOARD_OFFSET + Vector2(160, 320) # 320x640 / 2
	camera.position = board_center
	# camera.zoom = Vector2(0.9,0.9)
	$Score.text = "0"
	$Lines.text = "0"
		
	spawn_piece() # Starts the game
	
func _on_piece_timer_timeout() -> void:
	if current_piece:
		# Try to move down, if hit, lock
		var moved = move_current_piece(Vector2(0, CELL_SIZE))
		if not moved:
			lock_piece()

		var format_score = "%d"
		var actual_score = format_score % Global.score
		$Score.text = actual_score

func _input(event):
	if not current_piece: return
	
	if event.is_action_pressed("move_left"):
		move_current_piece(Vector2(-CELL_SIZE, 0))
	elif event.is_action_pressed("move_right"):
		move_current_piece(Vector2(CELL_SIZE,0))
	elif event.is_action_pressed("rotate"):
		rotate_current_piece()
	elif event.is_action_pressed("drop_hard"):
		var last_result = move_current_piece(Vector2(0, CELL_SIZE))
		while last_result == true:
			Global.score += 2
			last_result = move_current_piece(Vector2(0, CELL_SIZE))

func _physics_process(delta: float) -> void:
	if Input.is_action_pressed("drop_soft"):
		move_current_piece(Vector2(0, CELL_SIZE))
		Global.score += 1

func spawn_piece():
	if tetromino_scene:
		current_piece = tetromino_scene.instantiate()
		
		# Pick random type
		var keys = TETROMINO_TYPES.keys() 
		var random_type = keys[randi() % keys.size()]
		var data = TETROMINO_TYPES[random_type]
		
		# Add to scene
		add_child(current_piece)
		current_piece.position = spawn_point.position # Set position to spawnpoint
		
		# Apply type to piece
		current_piece.setup(data.shape, data.texture, data.tile_id, CELL_SIZE)
	
		# Game Over
		if not is_pos_valid(current_piece):
			game_over()
		
	else:
		print("Error - we fucked up with the spawning")

# Locks piece in place when it hits bottom
func lock_piece():
	# Get tile ID
	var piece_id = current_piece.tile_id
	
	for block in current_piece.get_children():
		if block is Sprite2D:
			# Get position
			var grid_pos = world_to_grid(block.global_position)
			
			# Update logic grid
			if grid_pos.y >= 0 and grid_pos.y < ROWS:
				grid[grid_pos.y][grid_pos.x] = 1
				
			# Update TileMapLayer
			tile_map.set_cell(grid_pos, piece_id, Vector2i(0,0))
			
	# Delete node
	current_piece.queue_free()
	current_piece = null
		
	clear_lines() 
	spawn_piece()

func move_current_piece(dir: Vector2) -> bool:
	if not current_piece: return false
	
	var old_pos = current_piece.position
	current_piece.position += dir
	
	if is_pos_valid(current_piece):
		return true
	else:
		current_piece.position = old_pos
		return false
		
func rotate_current_piece():
	if not current_piece: return
	
	# Save old positions
	var old_positions = []
	for block in current_piece.get_children():
		if block is Sprite2D:
			old_positions.append(block.position)
			
			# Apply rotation to local positions
			var x = block.position.x
			var y = block.position.y
			block.position = Vector2(-y, x)
		
	if not is_pos_valid(current_piece):
		var i = 0
		for block in current_piece.get_children():
			if block is Sprite2D:
				block.position = old_positions[i]
				i += 1

func is_pos_valid(piece: Node2D) -> bool:
	# Loop through every block in the Tetromino
	for block in piece.get_children():
		if block is Sprite2D:
			# Get the block's position
			var grid_pos = world_to_grid(block.global_position)
			
			# Check game arena boundaries
			if grid_pos.x < 0 or grid_pos.x >= COLS or grid_pos.y >= ROWS:
				return false
			# Check if cells are occupied
			if grid[grid_pos.y][grid_pos.x] != 0:
				return false
	return true
	
func clear_lines():
	var lines_cleared = 0
		
	for y in range(ROWS - 1, -1, -1):
		if not 0 in grid[y]:
			delete_row(y)
			shift_rows(y)
			lines_cleared += 1
			lines += 1
			var actual_lines = format_lines % lines
			$Lines.text = actual_lines
			y += 1
	if lines_cleared > 0:
		Global.score += 100 + (lines_cleared - 1) * 200

func delete_row(y: int):
	for x in range(COLS):
		grid[y][x] = 0
	# -1 as source_id removes tile
		tile_map.set_cell(Vector2i(x, y), -1)

func shift_rows(cleared_y: int):
	# Start with row above cleared and then move down
	for y in range(cleared_y - 1, -1, -1):
		for x in range(COLS):
			var tile_id = tile_map.get_cell_source_id(Vector2i(x, y))
			
			grid[y+1][x] = grid[y][x]
			grid[y][x] = 0
			
			tile_map.set_cell(Vector2i(x, y + 1), tile_id, Vector2i(0, 0))
			tile_map.set_cell(Vector2i(x, y), -1)
			
			
	
# Converts a pixel position to grid coordinates
func world_to_grid(world_pos: Vector2) -> Vector2i:
	
	# Fetch position relative to background
	var local_to_bg = world_pos - background.global_position
	var local_to_board = local_to_bg - BOARD_OFFSET
	
	return Vector2i(floori(local_to_board.x / CELL_SIZE), floori(local_to_board.y / CELL_SIZE))
	
func game_over():
	print("Game Over!")
	get_tree().change_scene_to_file("res://game_over.tscn")
