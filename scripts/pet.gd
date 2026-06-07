
extends Area2D

# 5-Stage Dragon Pet Script

var player: CharacterBody2D = null
var pet_level: int = 1
var cooldown_timer: float = 0.0

# Egg bounce settings (Level 1)
var egg_angle: float = 0.0
var egg_damage: float = 12.0
var egg_hit_cooldowns = {} # body -> time remaining

# Visual components
var visual_rect: ColorRect = null
var aura_rect: ColorRect = null

# Offsets for following
var follow_offset: Vector2 = Vector2(-50, -30)
var hover_timer: float = 0.0

func _ready():
	player = get_parent()
	
	# Enable Area2D collision checks
	collision_layer = 0
	collision_mask = 2 # Detect enemies
	connect("body_entered", _on_body_entered)
	
	# Create visual representation
	visual_rect = ColorRect.new()
	visual_rect.name = "PetVisual"
	add_child(visual_rect)
	
	# Create aura (used for Level 5 Ancient Dragon)
	aura_rect = ColorRect.new()
	aura_rect.name = "PetAura"
	add_child(aura_rect)
	aura_rect.hide()
	
	# Create collider shape
	var col = CollisionShape2D.new()
	col.name = "PetCollider"
	var shape = CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	add_child(col)
	
	# Configure based on starting level
	update_appearance()

func _process(delta):
	if not player or is_instance_valid(player) == false:
		return
		
	# Update hit cooldowns for egg collision
	var keys = egg_hit_cooldowns.keys()
	for key in keys:
		egg_hit_cooldowns[key] -= delta
		if egg_hit_cooldowns[key] <= 0:
			egg_hit_cooldowns.erase(key)
			
	# Behavior & Movement based on Level
	match pet_level:
		1:
			_process_egg_behavior(delta)
		2:
			_process_hatch_behavior(delta)
		3:
			_process_hering_behavior(delta)
		4:
			_process_leviathan_behavior(delta)
		5:
			_process_ancient_behavior(delta)

func _process_egg_behavior(delta):
	# Egg bounces around the player
	egg_angle += delta * 3.0
	if egg_angle >= PI * 2.0:
		egg_angle -= PI * 2.0
		
	var target_offset = Vector2(cos(egg_angle), sin(egg_angle) * 0.4) * 80.0
	# Add a hopping/bouncing height offset
	target_offset.y -= abs(sin(egg_angle * 4.0)) * 25.0
	
	global_position = global_position.lerp(player.global_position + target_offset, 10.0 * delta)

func _process_hatch_behavior(delta):
	# Baby dragon follows player with lag
	var target_pos = player.global_position + follow_offset
	global_position = global_position.lerp(target_pos, 4.0 * delta)
	
	# Shoot standard ember at nearest enemy
	cooldown_timer -= delta
	if cooldown_timer <= 0:
		shoot_weapon(0) # Type.EMBER
		cooldown_timer = 1.5

func _process_hering_behavior(delta):
	# Flying dragon hovers up and down using a sine wave
	hover_timer += delta * 4.0
	var hover_offset = Vector2(follow_offset.x, follow_offset.y + sin(hover_timer) * 12.0)
	global_position = global_position.lerp(player.global_position + hover_offset, 5.0 * delta)
	
	# Shoot penetrating fireball
	cooldown_timer -= delta
	if cooldown_timer <= 0:
		shoot_weapon(1) # Type.FIREBALL_PENETRATE
		cooldown_timer = 1.2

func _process_leviathan_behavior(delta):
	# Leviathan follows player
	hover_timer += delta * 4.0
	var hover_offset = Vector2(follow_offset.x * 1.2, follow_offset.y + sin(hover_timer) * 15.0)
	global_position = global_position.lerp(player.global_position + hover_offset, 5.0 * delta)
	
	# Shoot explosive fireball
	cooldown_timer -= delta
	if cooldown_timer <= 0:
		shoot_weapon(2) # Type.FIREBALL_EXPLOSIVE
		cooldown_timer = 1.0

func _process_ancient_behavior(delta):
	# Ancient Dragon hovers close to player with aura pulsing
	hover_timer += delta * 4.0
	var hover_offset = Vector2(follow_offset.x * 1.5, follow_offset.y - 20.0 + sin(hover_timer) * 20.0)
	global_position = global_position.lerp(player.global_position + hover_offset, 6.0 * delta)
	
	# Pulse aura scale
	if is_instance_valid(aura_rect):
		var pulse = 1.2 + sin(hover_timer * 2.0) * 0.15
		aura_rect.scale = Vector2(pulse, pulse)
		
	# Breathes fire line periodically
	cooldown_timer -= delta
	if cooldown_timer <= 0:
		breathe_fire()
		cooldown_timer = 3.5

func shoot_weapon(bullet_type: int):
	var closest = find_closest_enemy(450.0)
	if closest:
		var dir = (closest.global_position - global_position).normalized()
		var proj_script = load("res://scripts/dragon_projectile.gd")
		if proj_script:
			var proj = Area2D.new()
			proj.set_script(proj_script)
			proj.name = "DragonProjectile"
			proj.global_position = global_position
			
			var dmg = 15.0
			var spd = 450.0
			
			# Scale stats slightly based on level
			if pet_level == 3:
				dmg = 25.0
			elif pet_level == 4:
				dmg = 45.0
				spd = 550.0
				
			proj.setup(bullet_type, dir, spd, dmg)
			get_tree().current_scene.add_child(proj)

func breathe_fire():
	var dir = Vector2.RIGHT
	
	# Fire in the direction the player is moving, or at nearest enemy
	var closest = find_closest_enemy(550.0)
	if closest:
		dir = (closest.global_position - global_position).normalized()
	else:
		# Fallback to player facing direction (implied by movement velocity)
		if player.velocity.length() > 10.0:
			dir = player.velocity.normalized()
			
	var proj_script = load("res://scripts/dragon_projectile.gd")
	if proj_script:
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.name = "DragonBreath"
		proj.global_position = global_position
		
		# High damage, 1.2 second duration breath
		proj.setup(3, dir, 0.0, 75.0, 1.2)
		get_tree().current_scene.add_child(proj)
		
		# Trigger heavy screen shake on breath
		shake_screen_heavy(3.0)

func find_closest_enemy(radius: float) -> CharacterBody2D:
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var closest: CharacterBody2D = null
	var min_dist = radius

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			var dist = global_position.distance_to(enemy.global_position)
			if dist < min_dist:
				min_dist = dist
				closest = enemy

	return closest

func _on_body_entered(body):
	# Egg physical impact damage (Only at Level 1)
	if pet_level == 1 and body.is_in_group("Enemy"):
		if not body in egg_hit_cooldowns:
			if body.has_method("take_damage"):
				body.take_damage(egg_damage)
				egg_hit_cooldowns[body] = 0.5 # Damage tick once per 0.5s per enemy

func upgrade(new_level: int):
	pet_level = new_level
	update_appearance()
	
	# Apply special level bonuses
	if pet_level == 4:
		# Plus 40 pixels magnet range
		if player and "magnet_radius" in player:
			player.magnet_radius += 40.0
			print("Leviathan unlocked: Player Magnet Radius +40!")
			
	print("Dragon upgraded to Form " + str(pet_level))

func update_appearance():
	if not is_instance_valid(visual_rect):
		return
		
	# Disable egg damage checks at higher levels
	if pet_level > 1:
		egg_hit_cooldowns.clear()
		
	match pet_level:
		1:
			# Egg: Pale Green oval shape
			visual_rect.size = Vector2(16, 22)
			visual_rect.position = -visual_rect.size / 2
			visual_rect.color = Color(0.6, 0.85, 0.6, 1.0) # Egg pale green
			
		2:
			# Hatch: Small Green block
			visual_rect.size = Vector2(18, 18)
			visual_rect.position = -visual_rect.size / 2
			visual_rect.color = Color.GREEN
			
		3:
			# Hering: Flying Green/Orange
			visual_rect.size = Vector2(24, 24)
			visual_rect.position = -visual_rect.size / 2
			visual_rect.color = Color.DARK_GREEN
			
		4:
			# Leviathan: Large Dark Red
			visual_rect.size = Vector2(34, 34)
			visual_rect.position = -visual_rect.size / 2
			visual_rect.color = Color.DARK_RED
			
		5:
			# Ancient: Massive Gold/Purple
			visual_rect.size = Vector2(46, 46)
			visual_rect.position = -visual_rect.size / 2
			visual_rect.color = Color.GOLD
			
			# Setup golden pulsing aura
			if is_instance_valid(aura_rect):
				aura_rect.show()
				aura_rect.size = Vector2(60, 60)
				aura_rect.position = -aura_rect.size / 2
				aura_rect.color = Color(1.0, 0.8, 0.0, 0.3) # Semitransparent gold

func shake_screen_heavy(intensity: float):
	var cam = player.get_node_or_null("Camera2D")
	if cam:
		# Shake loop
		for i in range(12):
			cam.offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
			await get_tree().create_timer(0.08).timeout
		if is_instance_valid(cam):
			cam.offset = Vector2.ZERO
