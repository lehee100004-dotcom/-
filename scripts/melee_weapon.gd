extends "res://scripts/weapon.gd"

var orbit_radius: float = 80.0
var blades: Array = []
var current_angle: float = 0.0

func _ready():
	weapon_name = "Holy Orbit Sword"
	base_damage = 15.0
	base_cooldown = 1.0 # Continuous anyway
	base_speed = 3.0 # Angular speed (rad/sec)
	super._ready()
	spawn_blades()

func _process(delta):
	# Custom movement for orbiting blades
	if not player or player.current_hp <= 0:
		return
		
	current_angle += current_speed * delta
	if current_angle >= PI * 2:
		current_angle -= PI * 2
		
	update_blade_positions()

func spawn_blades():
	# Clear existing blades
	for blade in blades:
		if is_instance_valid(blade):
			blade.queue_free()
	blades.clear()

	# Number of blades based on level: Level 1 = 1, Level 3 = 2, Level 5 = 3
	var blade_count = 1 + int((level - 1) / 2.0)
	
	for i in range(blade_count):
		# Create an Area2D container
		var blade = Area2D.new()
		blade.name = "Blade" + str(i)
		
		# Set collision mask to detect enemies (Layer 1 is default, let's just make it overlap)
		blade.collision_layer = 0
		blade.collision_mask = 2 # Detect enemies on layer 2
		
		# Create visual
		var rect = ColorRect.new()
		rect.size = Vector2(12, 48)
		rect.position = -rect.size / 2 # Center it
		rect.color = Color.RED
		blade.add_child(rect)
		
		# Create collision shape
		var col = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = rect.size
		col.shape = shape
		blade.add_child(col)
		
		# Attach script/logic for hitting
		blade.connect("body_entered", _on_blade_body_entered.bind(blade))
		
		add_child(blade)
		blades.append(blade)

	update_blade_positions()

func update_blade_positions():
	var count = blades.size()
	if count == 0:
		return

	var angle_step = (PI * 2) / count
	for i in range(count):
		var blade = blades[i]
		if not is_instance_valid(blade):
			continue
			
		var angle = current_angle + (i * angle_step)
		var offset = Vector2(cos(angle), sin(angle)) * orbit_radius
		blade.position = offset
		blade.rotation = angle + PI/2 # Rotate to point outward

func _on_blade_body_entered(body, _blade):
	if body.is_in_group("Enemy"):
		if body.has_method("take_damage"):
			body.take_damage(get_damage())

func upgrade():
	super.upgrade()
	spawn_blades()

func _input(event):
	if event.is_action_pressed("click"):
		if player and player.current_hp > 0 and not get_tree().paused:
			var mouse_pos = get_global_mouse_position()
			var dir = (mouse_pos - global_position).normalized()
			spawn_slash(dir)

func spawn_slash(dir: Vector2):
	var slash = Area2D.new()
	slash.name = "MeleeSlash"
	slash.collision_layer = 0
	slash.collision_mask = 2 # Detect enemies
	
	slash.global_position = global_position + dir * 40.0
	slash.rotation = dir.angle()
	
	var rect = ColorRect.new()
	rect.size = Vector2(60, 20)
	rect.position = -rect.size / 2
	rect.color = Color.ORANGE
	slash.add_child(rect)
	
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	slash.add_child(col)
	
	slash.connect("body_entered", func(body):
		if body.is_in_group("Enemy"):
			if body.has_method("take_damage"):
				body.take_damage(get_damage() * 1.5)
	)
	
	get_tree().current_scene.add_child(slash)
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(slash):
		slash.queue_free()
