extends "res://scripts/weapon.gd"

var detection_radius: float = 400.0

# Ammunition & Reload settings
var max_ammo: int = 6
var current_ammo: int = 6
var reload_time: float = 1.5
var is_reloading: bool = false
var reload_timer: float = 0.0

# Click rate limit (prevent rapid/spam firing)
var click_cooldown: float = 0.3
var click_cooldown_timer: float = 0.0

func _ready():
	weapon_name = "Magic Pistol"
	base_damage = 12.0
	base_cooldown = 1.2
	base_speed = 450.0
	super._ready()

func update_stats():
	super.update_stats()
	max_ammo = 6 + (level - 1) * 2
	reload_time = max(0.6, 1.5 - (level - 1) * 0.15)
	# Refill ammo on upgrade
	current_ammo = max_ammo

func _process(delta):
	# Handle click cooldown
	if click_cooldown_timer > 0.0:
		click_cooldown_timer -= delta
		
	# Handle reload
	if is_reloading:
		reload_timer -= delta
		if reload_timer <= 0:
			finish_reload()

func attack():
	if is_reloading:
		return
		
	if current_ammo <= 0:
		start_reload()
		return
		
	var target = find_closest_enemy()
	var shoot_dir = Vector2.RIGHT

	if target:
		shoot_dir = (target.global_position - global_position).normalized()
	else:
		# Shoot in random direction
		var angle = randf_range(0.0, PI * 2.0)
		shoot_dir = Vector2(cos(angle), sin(angle))

	spawn_projectile(shoot_dir)
	current_ammo -= 1
	
	if current_ammo <= 0:
		start_reload()

func spawn_projectile(dir: Vector2):
	var proj_script = load("res://scripts/projectile.gd")
	if proj_script:
		var proj = Area2D.new()
		proj.set_script(proj_script)
		proj.name = "MagicProjectile"
		
		# Set positions
		proj.global_position = global_position
		
		# Set logic parameters
		proj.setup(dir, current_speed, get_damage())
		
		# Add to the root game scene so it travels independently of player movement
		get_tree().current_scene.add_child(proj)

func find_closest_enemy() -> CharacterBody2D:
	var enemies = get_tree().get_nodes_in_group("Enemy")
	var closest: CharacterBody2D = null
	var min_dist = INF

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			var dist = global_position.distance_to(enemy.global_position)
			if dist < min_dist and dist <= detection_radius:
				min_dist = dist
				closest = enemy

	return closest

func start_reload():
	if is_reloading:
		return
	is_reloading = true
	reload_timer = reload_time

func finish_reload():
	is_reloading = false
	current_ammo = max_ammo

func _input(event):
	if event.is_action_pressed("click"):
		if player and player.current_hp > 0 and not get_tree().paused:
			if click_cooldown_timer > 0.0:
				return # Prevent rapid continuous firing
			if is_reloading:
				return
			if current_ammo <= 0:
				start_reload()
				return
				
			var mouse_pos = get_global_mouse_position()
			var dir = (mouse_pos - global_position).normalized()
			spawn_projectile(dir)
			current_ammo -= 1
			click_cooldown_timer = click_cooldown
			
			if current_ammo <= 0:
				start_reload()
				
	# Manual reload with R key
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		if player and player.current_hp > 0 and not get_tree().paused:
			if not is_reloading and current_ammo < max_ammo:
				start_reload()

