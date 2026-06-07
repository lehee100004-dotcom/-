extends Node2D

var spawn_radius: float = 700.0
var spawn_timer: float = 0.0

var player: CharacterBody2D = null

# Wave configurations
# Time in seconds, spawn interval, pool of enemy presets
var wave_tiers = [
	{
		"name": "Early (Goblins)",
		"start_time": 0.0,
		"interval": 2.0,
		"enemies": [
			{"name": "Goblin", "hp": 15.0, "speed": 120.0, "damage": 5.0, "xp": 10, "color": Color.GREEN}
		]
	},
	{
		"name": "Mid (Orcs Added)",
		"start_time": 60.0,
		"interval": 1.2,
		"enemies": [
			{"name": "Goblin", "hp": 15.0, "speed": 120.0, "damage": 5.0, "xp": 10, "color": Color.GREEN},
			{"name": "Orc", "hp": 40.0, "speed": 90.0, "damage": 12.0, "xp": 25, "color": Color.SADDLE_BROWN}
		]
	},
	{
		"name": "Late (Demons Added)",
		"start_time": 180.0,
		"interval": 0.6,
		"enemies": [
			{"name": "Goblin", "hp": 15.0, "speed": 120.0, "damage": 5.0, "xp": 10, "color": Color.GREEN},
			{"name": "Orc", "hp": 40.0, "speed": 90.0, "damage": 12.0, "xp": 25, "color": Color.SADDLE_BROWN},
			{"name": "Demon", "hp": 150.0, "speed": 80.0, "damage": 25.0, "xp": 100, "color": Color.RED}
		]
	},
	{
		"name": "Horde (Fast Spawns)",
		"start_time": 300.0,
		"interval": 0.3,
		"enemies": [
			{"name": "Goblin", "hp": 15.0, "speed": 130.0, "damage": 6.0, "xp": 10, "color": Color.GREEN},
			{"name": "Orc", "hp": 40.0, "speed": 100.0, "damage": 15.0, "xp": 25, "color": Color.SADDLE_BROWN},
			{"name": "Demon", "hp": 150.0, "speed": 90.0, "damage": 30.0, "xp": 100, "color": Color.RED}
		]
	},
	{
		"name": "Apocalypse (Endless Horde)",
		"start_time": 600.0,
		"interval": 0.15,
		"enemies": [
			{"name": "Orc", "hp": 50.0, "speed": 110.0, "damage": 20.0, "xp": 25, "color": Color.SADDLE_BROWN},
			{"name": "Demon", "hp": 200.0, "speed": 100.0, "damage": 35.0, "xp": 100, "color": Color.RED}
		]
	}
]

var current_tier_index: int = 0

func _ready():
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		player = players[0]
	call_deferred("spawn_obstacles")

func _process(delta):
	if Global.current_state != Global.GameState.PLAYING:
		return
		
	if not player or is_instance_valid(player) == false:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player = players[0]
		return

	# Increment global timer
	Global.survival_time += delta
	if not Global.infinite_mode and Global.survival_time >= Global.max_survival_time:
		Global.trigger_victory()
		return

	# Update current wave tier
	update_wave_tier()

	# Spawn timer
	var current_tier = wave_tiers[current_tier_index]
	spawn_timer += delta
	if spawn_timer >= current_tier["interval"]:
		spawn_enemy(current_tier["enemies"])
		spawn_timer = 0.0

func update_wave_tier():
	var target_index = 0
	for i in range(wave_tiers.size()):
		if Global.survival_time >= wave_tiers[i]["start_time"]:
			target_index = i
	
	if target_index != current_tier_index:
		current_tier_index = target_index
		print("Advanced to Wave: " + wave_tiers[current_tier_index]["name"])

func spawn_enemy(enemy_pool: Array):
	# Choose random preset
	var preset = enemy_pool[randi() % enemy_pool.size()]
	
	# Random location around player outside view
	var angle = randf_range(0.0, PI * 2.0)
	var spawn_pos = player.global_position + Vector2(cos(angle), sin(angle)) * spawn_radius
	
	# Load and instance enemy
	var enemy_script = load("res://scripts/enemy.gd")
	if enemy_script:
		var enemy = CharacterBody2D.new()
		enemy.set_script(enemy_script)
		enemy.name = "Enemy_" + preset["name"]
		
		# Map and Mode difficulty multipliers
		var map_mult = Global.map_presets[Global.selected_map]["difficulty_multiplier"]
		var diff_mult = Global.difficulty_multipliers[Global.selected_difficulty]
		var base_mult = map_mult * diff_mult
		
		# Difficulty multiplier based on time
		var time_multiplier = 1.0 + (Global.survival_time * 0.004) 
		var total_mult = base_mult * time_multiplier
		
		# Set properties
		enemy.max_hp = preset["hp"] * total_mult
		enemy.speed = preset["speed"] * (1.0 + Global.survival_time * 0.0005)
		enemy.damage = preset["damage"] * total_mult
		enemy.xp_reward = preset["xp"]
		enemy.enemy_color = preset["color"]
		
		# Set position
		enemy.global_position = spawn_pos
		
		get_tree().current_scene.add_child(enemy)

func spawn_obstacles():
	var map_info = Global.map_presets[Global.selected_map]
	var count = map_info["obstacle_count"]
	var color = map_info["obstacle_color"]
	
	# Set atmospheric background color for the map
	RenderingServer.set_default_clear_color(map_info["bg_color"])
	
	for i in range(count):
		var angle = randf_range(0.0, PI * 2.0)
		var dist = randf_range(200.0, 1000.0)
		var pos = Vector2(576, 324) + Vector2(cos(angle), sin(angle)) * dist
		
		if Global.selected_map == "volcano":
			var lava = Area2D.new()
			lava.name = "LavaPool"
			lava.global_position = pos
			lava.collision_layer = 0
			lava.collision_mask = 1
			
			var rect = ColorRect.new()
			rect.size = Vector2(80, 80)
			rect.position = -rect.size / 2
			rect.color = Color(1.0, 0.2, 0.0, 0.5)
			lava.add_child(rect)
			
			var col = CollisionShape2D.new()
			var shape = CircleShape2D.new()
			shape.radius = 40.0
			col.shape = shape
			lava.add_child(col)
			
			var damage_script = load("res://scripts/lava_pool.gd")
			if damage_script:
				lava.set_script(damage_script)
				
			get_parent().call_deferred("add_child", lava)
		else:
			var obs = StaticBody2D.new()
			obs.name = "Obstacle"
			obs.global_position = pos
			obs.collision_layer = 1
			obs.collision_mask = 3
			
			var rect = ColorRect.new()
			rect.size = Vector2(40, 40)
			rect.position = -rect.size / 2
			rect.color = color
			obs.add_child(rect)
			
			var col = CollisionShape2D.new()
			var shape = RectangleShape2D.new()
			shape.size = rect.size
			col.shape = shape
			obs.add_child(col)
			
			get_parent().call_deferred("add_child", obs)
