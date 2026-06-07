extends Area2D

var xp_value: int = 10
var magnet_radius: float = 120.0
var base_speed: float = 100.0
var max_speed: float = 800.0

var current_speed: float = 100.0
var player: CharacterBody2D = null
var attracted: bool = false

func _ready():
	collision_layer = 4 # Layer 3 for collectables
	collision_mask = 1  # Detect player on Layer 1
	
	# Visual representation
	var rect = ColorRect.new()
	rect.size = Vector2(8, 8)
	rect.position = -rect.size / 2
	rect.color = Color.YELLOW
	add_child(rect)
	
	# Collider
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 6.0
	col.shape = shape
	add_child(col)
	
	# Connect overlap
	connect("body_entered", _on_body_entered)

func _process(delta):
	if not player or is_instance_valid(player) == false:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player = players[0]
		return
		
	var current_magnet = magnet_radius
	if player and "magnet_radius" in player:
		current_magnet = player.magnet_radius

	var dist = global_position.distance_to(player.global_position)
	if not attracted and dist <= current_magnet:
		attracted = true
		
	if attracted:
		current_speed = min(max_speed, current_speed + delta * 500.0)
		global_position = global_position.move_toward(player.global_position, current_speed * delta)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		if body.has_method("add_xp"):
			body.add_xp(xp_value)
		queue_free()
