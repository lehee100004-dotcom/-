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

# Boss settings
var is_boss: bool = false
var boss_name: String = ""
var boss_tier: int = 1
var map_type: String = "grasslands"
var boss_cooldown: float = 3.0
var boss_timer: float = 0.0

# Boss internal state variables
var is_jumping: bool = false
var jump_target: Vector2 = Vector2.ZERO
var jump_timer: float = 0.0
var is_burrowed: bool = false
var burrow_timer: float = 0.0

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
	
	# If boss, make it significantly larger
	if is_boss:
		var size_mult = 2.0 + (boss_tier * 0.4) # Tier 1: 2.4x, Tier 6: 4.4x size!
		rect.size = Vector2(24, 24) * size_mult
		
		# Boss name text label above
		var name_label = Label.new()
		name_label.name = "BossNameLabel"
		name_label.text = boss_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 12 + boss_tier)
		name_label.add_theme_color_override("font_outline_color", Color.BLACK)
		name_label.add_theme_constant_override("outline_size", 4)
		name_label.size = Vector2(200, 20)
		name_label.position = Vector2(-100, -rect.size.y/2 - 32)
		add_child(name_label)
		
		# Boss HP bar above
		var hp_bar = ProgressBar.new()
		hp_bar.name = "BossHPBar"
		hp_bar.size = Vector2(rect.size.x, 8)
		hp_bar.position = Vector2(-rect.size.x/2, -rect.size.y/2 - 12)
		hp_bar.show_percentage = false
		
		var sb_fill = StyleBoxFlat.new()
		sb_fill.bg_color = Color.RED
		hp_bar.add_theme_stylebox_override("fill", sb_fill)
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color.BLACK
		hp_bar.add_theme_stylebox_override("background", sb_bg)
		
		add_child(hp_bar)
		update_boss_hp_bar()
		
		# Adjust cooldown based on tier/type
		boss_cooldown = 4.0 - (boss_tier * 0.2)
		if boss_cooldown < 1.5:
			boss_cooldown = 1.5
			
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

func update_boss_hp_bar():
	var hp_bar = get_node_or_null("BossHPBar")
	if hp_bar:
		hp_bar.max_value = max_hp
		hp_bar.value = current_hp

func _physics_process(delta):
	if not player or is_instance_valid(player) == false:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player = players[0]
		return
		
	# Process boss patterns
	if is_boss:
		_process_boss_pattern(delta)
		
		# Special boss movements
		if is_jumping:
			jump_timer -= delta
			global_position = global_position.move_toward(jump_target, speed * 2.5 * delta)
			var vis = get_node_or_null("Visual")
			if vis:
				var scale_factor = 1.0 + sin((jump_timer / 1.2) * PI) * 0.8
				vis.scale = Vector2(scale_factor, scale_factor)
			if jump_timer <= 0:
				is_jumping = false
				land_jump()
			return # Skip normal movement
			
		elif is_burrowed:
			burrow_timer -= delta
			global_position = global_position.move_toward(player.global_position, speed * 1.5 * delta)
			if burrow_timer <= 0:
				is_burrowed = false
				emerge_burrow()
			return # Skip normal movement
			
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
	# Bosses are resistant to knockback (immune)
	if is_boss:
		return
	knockback_vector = force_vector

func take_damage(amount: float):
	current_hp -= amount
	
	# Flash white briefly
	var visual = get_node_or_null("Visual")
	if visual:
		visual.color = Color.WHITE
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(visual):
			visual.color = enemy_color
			
	if is_boss:
		update_boss_hp_bar()
			
	if current_hp <= 0:
		die()

func die():
	if is_boss and map_type == "volcano" and boss_tier == 1:
		split_magma_cube()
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

# ----------------- Boss Skill Logic -----------------

func _process_boss_pattern(delta):
	boss_timer += delta
	if boss_timer >= boss_cooldown:
		boss_timer = 0.0
		execute_boss_skill()

func execute_boss_skill():
	if not player or is_instance_valid(player) == false:
		return
		
	if map_type == "grasslands":
		match boss_tier:
			1: start_jump()
			2: dash_and_slash()
			3: spawn_leaf_storm()
			4: howl_summon()
			5: shoot_stone_beam()
			6: shoot_chimera_waves()
	elif map_type == "desert":
		match boss_tier:
			1: shoot_radial_needles(12, Color.GOLDENROD)
			2: start_burrow()
			3: shoot_homing_curses()
			4: spawn_sandstorm()
			5: poison_sting_dash()
			6: spawn_fire_pillars()
	else: # volcano
		match boss_tier:
			1: spawn_lava_pool_under_boss()
			2: spawn_lava_pool_under_boss() # also represents basilisk trail
			3: spawn_fire_ring()
			4: shoot_meteors()
			5: shoot_sword_slashes()
			6: shoot_dragon_lord_breath()

func start_jump():
	is_jumping = true
	jump_target = player.global_position
	jump_timer = 1.2
	
func land_jump():
	var vis = get_node_or_null("Visual")
	if vis:
		vis.scale = Vector2(1, 1)
	if global_position.distance_to(player.global_position) < 120.0:
		player.take_damage(damage * 1.5)
	shoot_radial_needles(8, Color.SKY_BLUE)

func shoot_radial_needles(count: int, proj_color: Color = Color.ORANGE, custom_size: Vector2 = Vector2(1.0, 1.0)):
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if not proj_script:
		return
	for i in range(count):
		var angle = (PI * 2.0 / count) * i
		var dir = Vector2(cos(angle), sin(angle))
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.global_position = global_position
		proj.setup(dir, 320.0, damage * 0.6, proj_color, 4.0, custom_size)
		get_tree().current_scene.add_child(proj)

func dash_and_slash():
	var dir = (player.global_position - global_position).normalized()
	var prev_speed = speed
	speed = speed * 4.0
	await get_tree().create_timer(0.4).timeout
	speed = prev_speed
	shoot_radial_needles(10, Color.SILVER, Vector2(1.5, 0.4))

func spawn_leaf_storm():
	var lava_script = load("res://scripts/lava_pool.gd")
	if lava_script:
		var storm = Area2D.new()
		storm.name = "LeafStorm"
		storm.global_position = player.global_position
		storm.collision_layer = 0
		storm.collision_mask = 1
		
		var rect = ColorRect.new()
		rect.size = Vector2(160, 160)
		rect.position = -rect.size / 2
		rect.color = Color(0.2, 0.8, 0.2, 0.35)
		storm.add_child(rect)
		
		var col = CollisionShape2D.new()
		var shape = CircleShape2D.new()
		shape.radius = 80.0
		col.shape = shape
		storm.add_child(col)
		
		storm.set_script(lava_script)
		storm.damage = damage * 0.4
		storm.damage_interval = 0.5
		
		get_tree().current_scene.add_child(storm)
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(storm):
			storm.queue_free()

func howl_summon():
	var enemy_script = load("res://scripts/enemy.gd")
	if not enemy_script:
		return
	for i in range(4):
		var angle = randf_range(0, PI*2)
		var spawn_pos = global_position + Vector2(cos(angle), sin(angle)) * 80.0
		var helper = CharacterBody2D.new()
		helper.set_script(enemy_script)
		helper.name = "Summoned_Minion"
		helper.max_hp = max_hp * 0.15
		helper.speed = speed * 1.2
		helper.damage = damage * 0.5
		helper.xp_reward = 0
		helper.enemy_color = Color.DIM_GRAY
		helper.global_position = spawn_pos
		get_tree().current_scene.add_child(helper)

func shoot_stone_beam():
	var dir = (player.global_position - global_position).normalized()
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if proj_script:
		var beam = Area2D.new()
		beam.set_script(proj_script)
		beam.global_position = global_position
		beam.setup(dir, 450.0, damage * 0.8, Color.GOLDENROD, 2.5, Vector2(4.0, 4.0))
		get_tree().current_scene.add_child(beam)
		
		beam.connect("body_entered", func(body):
			if body.is_in_group("Player"):
				if "speed" in body:
					body.speed = body.speed * 0.4
					await get_tree().create_timer(2.5).timeout
					if is_instance_valid(body) and "speed" in body:
						body.update_stats()
		)

func shoot_chimera_waves():
	shoot_radial_needles(12, Color.MEDIUM_PURPLE)
	var dir = (player.global_position - global_position).normalized()
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if proj_script:
		for angle_offset in [-0.25, 0.0, 0.25]:
			var shot_dir = dir.rotated(angle_offset)
			var proj = Area2D.new()
			proj.set_script(proj_script)
			proj.global_position = global_position
			proj.setup(shot_dir, 380.0, damage * 0.9, Color.DARK_RED, 4.0, Vector2(2.5, 2.5))
			get_tree().current_scene.add_child(proj)

func start_burrow():
	is_burrowed = true
	burrow_timer = 2.0
	var vis = get_node_or_null("Visual")
	if vis:
		vis.color.a = 0.2
	collision_layer = 0
	collision_mask = 0
	
func emerge_burrow():
	var vis = get_node_or_null("Visual")
	if vis:
		vis.color.a = 1.0
	collision_layer = 2
	collision_mask = 3
	if global_position.distance_to(player.global_position) < 100.0:
		player.take_damage(damage * 1.8)
	shoot_radial_needles(8, Color.SANDY_BROWN)

func shoot_homing_curses():
	var dir = (player.global_position - global_position).normalized()
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if proj_script:
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.global_position = global_position
		proj.setup(dir, 180.0, damage * 0.9, Color.DARK_ORCHID, 5.0, Vector2(2.0, 2.0))
		proj.tracking_player = true
		get_tree().current_scene.add_child(proj)

func spawn_sandstorm():
	var cam = player.get_node_or_null("Camera2D")
	if cam:
		cam.offset = Vector2(randf_range(-10, 10), randf_range(-10, 10))
		await get_tree().create_timer(0.5).timeout
		if is_instance_valid(cam):
			cam.offset = Vector2.ZERO
	shoot_radial_needles(4, Color.PALE_GOLDENROD, Vector2(2.0, 0.5))

func poison_sting_dash():
	var dir = (player.global_position - global_position).normalized()
	var prev_speed = speed
	speed = speed * 4.5
	await get_tree().create_timer(0.35).timeout
	speed = prev_speed
	if global_position.distance_to(player.global_position) < 80.0:
		player.take_damage(damage * 1.3)
		for i in range(5):
			await get_tree().create_timer(0.8).timeout
			if is_instance_valid(player) and player.current_hp > 0:
				player.take_damage(damage * 0.15)

func spawn_fire_pillars():
	var target_pos = player.global_position
	var warn = ColorRect.new()
	warn.size = Vector2(80, 80)
	warn.position = target_pos - warn.size / 2
	warn.color = Color(1.0, 0.0, 0.0, 0.3)
	get_tree().current_scene.add_child(warn)
	
	await get_tree().create_timer(1.2).timeout
	
	if is_instance_valid(warn):
		warn.queue_free()
		
	var pillar = Area2D.new()
	pillar.name = "FirePillar"
	pillar.global_position = target_pos
	pillar.collision_layer = 0
	pillar.collision_mask = 1
	
	var rect = ColorRect.new()
	rect.size = Vector2(80, 80)
	rect.position = -rect.size / 2
	rect.color = Color(1.0, 0.4, 0.0, 0.8)
	pillar.add_child(rect)
	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 40.0
	col.shape = shape
	pillar.add_child(col)
	
	var lava_script = load("res://scripts/lava_pool.gd")
	if lava_script:
		pillar.set_script(lava_script)
		pillar.damage = damage * 1.5
		pillar.damage_interval = 0.2
		
	get_tree().current_scene.add_child(pillar)
	await get_tree().create_timer(1.5).timeout
	if is_instance_valid(pillar):
		pillar.queue_free()

func spawn_lava_pool_under_boss():
	var pool_script = load("res://scripts/lava_pool.gd")
	if pool_script:
		var pool = Area2D.new()
		pool.name = "BossLava"
		pool.global_position = global_position
		pool.collision_layer = 0
		pool.collision_mask = 1
		
		var rect = ColorRect.new()
		rect.size = Vector2(60, 60)
		rect.position = -rect.size / 2
		rect.color = Color(1.0, 0.3, 0.0, 0.4)
		pool.add_child(rect)
		
		var col = CollisionShape2D.new()
		var shape = CircleShape2D.new()
		shape.radius = 30.0
		col.shape = shape
		pool.add_child(col)
		
		pool.set_script(pool_script)
		pool.damage = damage * 0.5
		pool.damage_interval = 0.5
		
		get_tree().current_scene.add_child(pool)
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(pool):
			pool.queue_free()

func split_magma_cube():
	var enemy_script = load("res://scripts/enemy.gd")
	if not enemy_script:
		return
	for i in range(2):
		var offset = Vector2(randf_range(-30, 30), randf_range(-30, 30))
		var cube = CharacterBody2D.new()
		cube.set_script(enemy_script)
		cube.name = "MagmaCubeSplit"
		cube.max_hp = max_hp * 0.4
		cube.speed = speed * 1.2
		cube.damage = damage * 0.7
		cube.xp_reward = xp_reward / 4
		cube.enemy_color = Color.ORANGE
		cube.global_position = global_position + offset
		
		cube.is_boss = true
		cube.boss_name = "미니 마그마 큐브 (Mini Magma)"
		cube.boss_tier = 0
		cube.map_type = "volcano"
		
		get_tree().current_scene.call_deferred("add_child", cube)

func spawn_fire_ring():
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if not proj_script:
		return
	for i in range(6):
		var angle = (PI * 2.0 / 6) * i
		var dir = Vector2(cos(angle), sin(angle))
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.global_position = global_position
		proj.setup(dir, 150.0, damage * 0.7, Color.RED, 6.0, Vector2(1.5, 1.5))
		get_tree().current_scene.add_child(proj)

func shoot_meteors():
	for i in range(3):
		var target_pos = player.global_position + Vector2(randf_range(-100, 100), randf_range(-100, 100))
		spawn_meteor_strike(target_pos)
		
func spawn_meteor_strike(target_pos: Vector2):
	var warn = ColorRect.new()
	warn.size = Vector2(90, 90)
	warn.position = target_pos - warn.size / 2
	warn.color = Color(1.0, 0.0, 0.0, 0.25)
	get_tree().current_scene.add_child(warn)
	
	await get_tree().create_timer(1.0).timeout
	
	if is_instance_valid(warn):
		warn.queue_free()
		
	var expl = Area2D.new()
	expl.global_position = target_pos
	expl.collision_layer = 0
	expl.collision_mask = 1
	
	var rect = ColorRect.new()
	rect.size = Vector2(90, 90)
	rect.position = -rect.size / 2
	rect.color = Color(1.0, 0.5, 0.0, 0.8)
	expl.add_child(rect)
	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 45.0
	col.shape = shape
	expl.add_child(col)
	
	expl.connect("body_entered", func(body):
		if body.is_in_group("Player"):
			body.take_damage(damage * 1.5)
	)
	
	get_tree().current_scene.add_child(expl)
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(expl):
		expl.queue_free()

func shoot_sword_slashes():
	var dir = (player.global_position - global_position).normalized()
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if proj_script:
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.global_position = global_position
		proj.setup(dir, 500.0, damage * 1.4, Color.DARK_ORCHID, 3.0, Vector2(5.0, 0.8))
		get_tree().current_scene.add_child(proj)

func shoot_dragon_lord_breath():
	var dir = (player.global_position - global_position).normalized()
	var proj_script = load("res://scripts/enemy_projectile.gd")
	if proj_script:
		for angle_offset in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			var shot_dir = dir.rotated(angle_offset)
			var proj = Area2D.new()
			proj.set_script(proj_script)
			proj.global_position = global_position
			proj.setup(shot_dir, 400.0, damage * 1.2, Color.DARK_RED, 3.0, Vector2(3.0, 3.0))
			get_tree().current_scene.add_child(proj)
	shoot_meteors()
