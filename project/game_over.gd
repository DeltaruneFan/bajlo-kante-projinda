extends Node2D

@onready var camera = $Camera2D

static var Game = preload("res://game.gd")

var game = Game.new()

func _ready() -> void:
	var format_score = "Final score: %d"
	var actual_score = format_score % Global.score
	$Final_score.text = actual_score
	#$Final_score.text = "Final score: 9999999"

func _input(event):
	if event.is_action_pressed("restart"):
		Global.score = 0
		get_tree().change_scene_to_file("res://game.tscn")
