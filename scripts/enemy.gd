extends CharacterBody2D

var max_hp: float = 15.0
var current_hp: float = 15.0
var speed: float = 120.0
var damage: float = 5.0
var xp_reward: int = 10
var enemy_color: Color = Color.GREEN

var player: CharacterBody2D = null
var damage_cooldown: float = 0.5
var damage_timer: float = 0.0

func _ready():
	add_to_group("Enemy")
	
	# Set layers
	collision_layer = 2 # Layer 2 for enemies
	collision_mask = 3  # Layer 1 for environment/player, Layer 2 for other enemies
	
	current_hp = max_hp
	
	# Create visuals
	var rect = ColorRect.new()
	rect.name = "Visual"
	rect.size = Vector2(24, 24)
	rect.position = -rect.size / 2
	rect.color = enemy_color
	add_child(rect)
	
	# Create collider
	var col = CollisionShape2D.new()
	col.name = "Collision"
	var shape = RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	add_child(col)

	# Find player
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		player = players[0]

func _physics_process(delta):
	if not player or is_instance_valid(player) == false:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player = players[0]
		return
		
	if knockback_vector.length() > 10.0:
		velocity = knockback_vector
		knockback_vector = knockback_vector.move_toward(Vector2.ZERO, 500.0 * delta)
	else:
		# Move towards player
		var dir = (player.global_position - global_position).normalized()
		velocity = dir * speed
	
	# Custom sliding collision
	var collision = move_and_collide(velocity * delta)
	if collision:
		var collider = collision.get_collider()
		if collider and collider.is_in_group("Player"):
			# Touch player
			if damage_timer <= 0:
				collider.take_damage(damage)
				damage_timer = damage_cooldown
				
	if damage_timer > 0:
		damage_timer -= delta

var knockback_vector: Vector2 = Vector2.ZERO

func apply_knockback(force_vector: Vector2):
	knockback_vector = force_vector


func take_damage(amount: float):
	current_hp -= amount
	# Flash white briefly (visual feedback)
	var visual = $Visual
	if visual:
		visual.color = Color.WHITE
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(visual):
			visual.color = enemy_color
			
	if current_hp <= 0:
		die()

func die():
	drop_xp()
	queue_free()

func drop_xp():
	var essence_script = load("res://scripts/essence.gd")
	if essence_script:
		var gem = Area2D.new()
		gem.set_script(essence_script)
		gem.name = "Essence"
		gem.global_position = global_position
		gem.xp_value = xp_reward
		get_tree().current_scene.call_deferred("add_child", gem)
