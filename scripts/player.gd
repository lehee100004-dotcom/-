extends CharacterBody2D

signal hp_changed(current_hp, max_hp)
signal xp_changed(current_xp, needed_xp)
signal level_up(new_level)

# Basic Stats
var max_hp: float = 100.0
var current_hp: float = 100.0
var speed: float = 250.0

var level: int = 1
var xp: int = 0
var xp_needed: int = 30

var active_weapon: Node = null

# Custom Upgrades
var damage_modifier: float = 1.0
var magnet_radius: float = 120.0

# Shield Upgrade
var shield_level: int = 0
var shield_active: bool = false
var shield_cooldown: float = 0.0
var shield_regen_time: float = 10.0
var shield_visual: ColorRect = null
var max_shield_charges: int = 1
var shield_charges: int = 0

# Invincibility frame
var invulnerability_timer: float = 0.0

# Pet Upgrade
var pet_level: int = 0
var pet_node: Area2D = null

var ammo_bar: ProgressBar = null

func _ready():
	# Configure player tag/group for enemy detection
	add_to_group("Player")
	
	# Load character data from Global singleton
	var preset = Global.character_presets[Global.selected_character]
	max_hp = preset["max_health"]
	current_hp = max_hp
	speed = preset["speed"]
	
	# Create basic visual representation (a color block)
	create_visuals(preset["color"])
	
	# Create shield visual (semitransparent blue outline)
	shield_visual = ColorRect.new()
	shield_visual.name = "ShieldVisual"
	shield_visual.size = Vector2(44, 44)
	shield_visual.position = -shield_visual.size / 2
	shield_visual.color = Color(0.0, 0.6, 1.0, 0.4)
	add_child(shield_visual)
	shield_visual.hide()
	
	# Create physics collider programmatically
	create_collider()
	
	# Emit initial signals
	hp_changed.emit(current_hp, max_hp)
	xp_changed.emit(xp, xp_needed)
	
	# Add starting weapon
	call_deferred("add_starting_weapon")
	
	# Create Ammo Bar above head dynamically
	ammo_bar = ProgressBar.new()
	ammo_bar.name = "AmmoBar"
	ammo_bar.size = Vector2(32, 5)
	ammo_bar.position = Vector2(-16, -28) # Center it above player
	ammo_bar.show_percentage = false
	
	var sb_bg = StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.1, 0.1, 0.1, 0.6)
	sb_bg.corner_radius_top_left = 2
	sb_bg.corner_radius_top_right = 2
	sb_bg.corner_radius_bottom_left = 2
	sb_bg.corner_radius_bottom_right = 2
	ammo_bar.add_theme_stylebox_override("background", sb_bg)
	
	var sb_fg = StyleBoxFlat.new()
	sb_fg.bg_color = Color(1.0, 0.8, 0.0, 0.9) # Gold/Yellow
	sb_fg.corner_radius_top_left = 2
	sb_fg.corner_radius_top_right = 2
	sb_fg.corner_radius_bottom_left = 2
	sb_fg.corner_radius_bottom_right = 2
	ammo_bar.add_theme_stylebox_override("fill", sb_fg)
	
	add_child(ammo_bar)
	ammo_bar.hide()

func _physics_process(delta):
	# Movement input (supports WASD and Arrow keys)
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	
	# Invincibility frame timer
	if invulnerability_timer > 0.0:
		invulnerability_timer -= delta
		# Flash player visual
		var vis = get_node_or_null("Visual")
		if vis:
			vis.modulate.a = 0.4 if int(invulnerability_timer * 15) % 2 == 0 else 1.0
	else:
		var vis = get_node_or_null("Visual")
		if vis and vis.modulate.a != 1.0:
			vis.modulate.a = 1.0
	
	# Shield regeneration
	if shield_level > 0 and not shield_active:
		shield_cooldown -= delta
		if shield_cooldown <= 0:
			activate_shield()
			
	# Update Ammo Bar
	update_ammo_bar()

func create_visuals(color: Color):
	var color_rect = ColorRect.new()
	color_rect.name = "Visual"
	color_rect.size = Vector2(32, 32)
	color_rect.position = -color_rect.size / 2 # Center it
	color_rect.color = color
	add_child(color_rect)

func create_collider():
	var col = CollisionShape2D.new()
	col.name = "Collision"
	var shape = RectangleShape2D.new()
	shape.size = Vector2(32, 32)
	col.shape = shape
	add_child(col)

func add_starting_weapon():
	var weapon_script_path = ""
	if Global.selected_character == "knight":
		weapon_script_path = "res://scripts/melee_weapon.gd"
	else:
		weapon_script_path = "res://scripts/projectile_weapon.gd"
		
	var weapon_script = load(weapon_script_path)
	if weapon_script:
		active_weapon = Node2D.new()
		active_weapon.set_script(weapon_script)
		active_weapon.name = "StartingWeapon"
		add_child(active_weapon)

func take_damage(amount: float):
	if current_hp <= 0:
		return
		
	# Invincible check
	if invulnerability_timer > 0.0:
		return
		
	# Shield block logic
	if shield_active and shield_charges > 0:
		shield_charges -= 1
		
		# Lvl 2+ Shield: Knockback nearby enemies on break/charge depletion
		if shield_level >= 2:
			knockback_nearby_enemies(350.0, 120.0)
			
		# Lvl 4+ Shield: Spikes reflex damage
		if shield_level >= 4:
			damage_nearby_enemies(40.0, 100.0)
			
		if shield_charges <= 0:
			deactivate_shield()
			# Lvl 5 Shield: Blast + invincibility
			if shield_level >= 5:
				trigger_shield_blast()
				invulnerability_timer = 2.0
		else:
			update_shield_visual()
			
		return # Damage blocked!
		
	current_hp = max(0.0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)
	
	if current_hp <= 0:
		die()

func heal(amount: float):
	if current_hp <= 0:
		return
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)

func add_xp(amount: int):
	if current_hp <= 0:
		return
		
	xp += amount
	while xp >= xp_needed:
		do_level_up()
	xp_changed.emit(xp, xp_needed)

func do_level_up():
	xp -= xp_needed
	level += 1
	xp_needed = int(30 + pow(level - 1, 1.8) * 40)
	
	# Full heal on level up
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	level_up.emit(level)

func die():
	Global.trigger_game_over()

# Shield Activation Methods
func activate_shield():
	shield_active = true
	if shield_level >= 5:
		max_shield_charges = 3
	elif shield_level >= 3:
		max_shield_charges = 2
	else:
		max_shield_charges = 1
	shield_charges = max_shield_charges
	update_shield_visual()

func deactivate_shield():
	shield_active = false
	shield_charges = 0
	
	var cd = shield_regen_time
	if shield_level >= 5:
		cd = 4.5
	elif shield_level >= 3:
		cd = 6.5
	shield_cooldown = cd
	
	update_shield_visual()

func update_shield_visual():
	if is_instance_valid(shield_visual) and shield_active and shield_charges > 0:
		shield_visual.show()
		var alpha = 0.15 + (float(shield_charges) / max_shield_charges) * 0.35
		if shield_level >= 4:
			shield_visual.color = Color(1.0, 0.4, 0.0, alpha) # orange spiky
		else:
			shield_visual.color = Color(0.0, 0.6, 1.0, alpha) # blue
			
		if shield_level >= 5:
			shield_visual.size = Vector2(52, 52)
		else:
			shield_visual.size = Vector2(44, 44)
		shield_visual.position = -shield_visual.size / 2
	else:
		if is_instance_valid(shield_visual):
			shield_visual.hide()

func knockback_nearby_enemies(force: float, radius: float):
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= radius:
				var dir = (enemy.global_position - global_position).normalized()
				if dir == Vector2.ZERO:
					dir = Vector2.UP
				if enemy.has_method("apply_knockback"):
					enemy.apply_knockback(dir * force)

func damage_nearby_enemies(dmg: float, radius: float):
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			var dist = global_position.distance_to(enemy.global_position)
			if dist <= radius:
				if enemy.has_method("take_damage"):
					enemy.take_damage(dmg)

func trigger_shield_blast():
	var blast = Area2D.new()
	blast.name = "ShieldBlast"
	blast.collision_layer = 0
	blast.collision_mask = 2
	blast.global_position = global_position
	
	var rect = ColorRect.new()
	rect.size = Vector2(250, 250)
	rect.position = -rect.size / 2
	rect.color = Color(0.0, 0.7, 1.0, 0.4)
	blast.add_child(rect)
	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 125.0
	col.shape = shape
	blast.add_child(col)
	
	blast.connect("body_entered", func(body):
		if body.is_in_group("Enemy") and body.has_method("take_damage"):
			body.take_damage(120.0)
	)
	
	get_tree().current_scene.add_child(blast)
	
	var cam = get_node_or_null("Camera2D")
	if cam:
		cam.offset = Vector2(randf_range(-4, 4), randf_range(-4, 4))
		await get_tree().create_timer(0.2).timeout
		if is_instance_valid(cam):
			cam.offset = Vector2.ZERO
			
	await get_tree().create_timer(0.25).timeout
	blast.queue_free()

# Upgrade Functions for Level Up UI
func upgrade_max_hp(percent: float):
	var increase = max_hp * percent
	max_hp += increase
	current_hp += increase
	hp_changed.emit(current_hp, max_hp)

func upgrade_speed(percent: float):
	speed += speed * percent

func upgrade_weapon():
	if active_weapon and active_weapon.has_method("upgrade"):
		active_weapon.upgrade()

func upgrade_shield():
	shield_level += 1
	deactivate_shield()
	shield_cooldown = 0.5 # Quick initial charge up

func upgrade_pet():
	pet_level += 1
	if not pet_node:
		var pet_script = load("res://scripts/pet.gd")
		if pet_script:
			pet_node = Area2D.new()
			pet_node.set_script(pet_script)
			pet_node.name = "CompanionPet"
			add_child(pet_node)
	else:
		pet_node.upgrade(pet_level)

func upgrade_magnet(percent: float):
	magnet_radius += magnet_radius * percent

func upgrade_damage(percent: float):
	damage_modifier += percent

func update_ammo_bar():
	if not is_instance_valid(ammo_bar):
		return
		
	var weapon = active_weapon
	if weapon and "max_ammo" in weapon:
		ammo_bar.show()
		ammo_bar.max_value = weapon.max_ammo
		
		if weapon.is_reloading:
			var progress = (weapon.reload_time - weapon.reload_timer) / weapon.reload_time
			ammo_bar.value = progress * weapon.max_ammo
			var sb = ammo_bar.get_theme_stylebox("fill").duplicate()
			sb.bg_color = Color(1.0, 0.3, 0.3, 0.9)
			ammo_bar.add_theme_stylebox_override("fill", sb)
		else:
			ammo_bar.value = weapon.current_ammo
			var sb = ammo_bar.get_theme_stylebox("fill").duplicate()
			sb.bg_color = Color(1.0, 0.8, 0.0, 0.9)
			ammo_bar.add_theme_stylebox_override("fill", sb)
	else:
		ammo_bar.hide()
