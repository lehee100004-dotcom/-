extends Area2D

var damage: float = 5.0
var damage_interval: float = 0.5
var timer: float = 0.0
var player_inside: CharacterBody2D = null

func _ready():
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)

func _process(delta):
	if player_inside:
		timer -= delta
		if timer <= 0:
			if player_inside.has_method("take_damage"):
				player_inside.take_damage(damage)
			timer = damage_interval

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_inside = body
		timer = 0.0 # Deal damage immediately upon entry

func _on_body_exited(body):
	if body == player_inside:
		player_inside = null
