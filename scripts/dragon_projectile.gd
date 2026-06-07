extends Area2D

enum Type { EMBER, FIREBALL_PENETRATE, FIREBALL_EXPLOSIVE, BREATH }

var type: Type = Type.EMBER
var direction: Vector2 = Vector2.RIGHT
var speed: float = 450.0
var damage: float = 10.0
var lifetime: float = 3.0

var hit_enemies = [] # Track hit enemies for penetrating shots

func setup(p_type: Type, dir: Vector2, spd: float, dmg: float, life: float = 3.0):
	type = p_type
	direction = dir.normalized()
	speed = spd
	damage = dmg
	lifetime = life

func _ready():
	collision_layer = 0
	collision_mask = 2 # Detect enemies
	
	# Configure visuals & colliders based on Type
	match type:
		Type.EMBER:
			# Visual
			var rect = ColorRect.new()
			rect.size = Vector2(8, 8)
			rect.position = -rect.size / 2
			rect.color = Color.ORANGE_RED
			add_child(rect)
			
			# Collider
			var col = CollisionShape2D.new()
			var shape = CircleShape2D.new()
			shape.radius = 4.0
			col.shape = shape
			add_child(col)
			
		Type.FIREBALL_PENETRATE:
			var rect = ColorRect.new()
			rect.size = Vector2(16, 16)
			rect.position = -rect.size / 2
			rect.color = Color.ORANGE
			add_child(rect)
			
			var col = CollisionShape2D.new()
			var shape = CircleShape2D.new()
			shape.radius = 8.0
			col.shape = shape
			add_child(col)
			
		Type.FIREBALL_EXPLOSIVE:
			var rect = ColorRect.new()
			rect.size = Vector2(24, 24)
			rect.position = -rect.size / 2
			rect.color = Color.RED
			add_child(rect)
			
			var col = CollisionShape2D.new()
			var shape = CircleShape2D.new()
			shape.radius = 12.0
			col.shape = shape
			add_child(col)
			
		Type.BREATH:
			# Fire breath is a large beam
			var rect = ColorRect.new()
			rect.size = Vector2(300, 60)
			rect.position = Vector2(0, -30) # pivot is at the spawn point
			rect.color = Color(1.0, 0.3, 0.0, 0.7) # Orange flame
			add_child(rect)
			
			var col = CollisionShape2D.new()
			var shape = RectangleShape2D.new()
			shape.size = rect.size
			col.shape = shape
			col.position = Vector2(150, 0)
			add_child(col)
			
			rotation = direction.angle()
			speed = 0.0 # Breathes in place
			
	connect("body_entered", _on_body_entered)
	
	# Lifetime timer
	var timer = get_tree().create_timer(lifetime)
	timer.connect("timeout", queue_free)

func _process(delta):
	if speed > 0:
		global_position += direction * speed * delta

func _on_body_entered(body):
	if not body.is_in_group("Enemy") or not body.has_method("take_damage"):
		return
		
	# Avoid duplicate damage for penetrating shots
	if body in hit_enemies:
		return
		
	match type:
		Type.EMBER:
			body.take_damage(damage)
			queue_free()
			
		Type.FIREBALL_PENETRATE:
			body.take_damage(damage)
			hit_enemies.append(body)
			
		Type.FIREBALL_EXPLOSIVE:
			trigger_explosion()
			queue_free()
			
		Type.BREATH:
			body.take_damage(damage)
			hit_enemies.append(body) # Burn once per breath tick

func trigger_explosion():
	# Spawn a visual explosion Area2D
	var expl = Area2D.new()
	expl.collision_layer = 0
	expl.collision_mask = 2
	expl.global_position = global_position
	
	# Visual
	var rect = ColorRect.new()
	rect.size = Vector2(120, 120)
	rect.position = -rect.size / 2
	rect.color = Color(1.0, 0.4, 0.0, 0.6)
	expl.add_child(rect)
	
	# Collider
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 60.0
	col.shape = shape
	expl.add_child(col)
	
	expl.connect("body_entered", func(body):
		if body.is_in_group("Enemy") and body.has_method("take_damage"):
			body.take_damage(damage * 0.8) # Splash damage is 80%
	)
	
	get_tree().current_scene.add_child(expl)
	
	# Shake screen slightly
	shake_screen(1.5)
	
	await get_tree().create_timer(0.2).timeout
	expl.queue_free()

func shake_screen(intensity: float):
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		var cam = players[0].get_node_or_null("Camera2D")
		if cam:
			# Simple offset shake
			cam.offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
			await get_tree().create_timer(0.15).timeout
			if is_instance_valid(cam):
				cam.offset = Vector2.ZERO
