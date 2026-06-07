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

var boss_spawned_states = [false, false, false, false, false, false]
var final_boss_node: CharacterBody2D = null
var final_boss_spawned: bool = false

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
	
	# Check for boss spawning (Tiers 1 to 6 every 300s, Tier 6 at 1750s)
	for i in range(1, 7):
		var spawn_time_trigger = i * 300.0
		if i == 6:
			spawn_time_trigger = 1750.0
			
		if Global.survival_time >= spawn_time_trigger and not boss_spawned_states[i - 1]:
			spawn_boss(i)
			
	# Victory conditions
	if not Global.infinite_mode:
		if Global.survival_time >= 1750.0:
			if final_boss_spawned and not is_instance_valid(final_boss_node):
				Global.trigger_victory()
				return
		if Global.survival_time >= Global.max_survival_time and not final_boss_spawned:
			spawn_boss(6)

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

func spawn_boss(tier: int):
	if tier < 1 or tier > 6:
		return
		
	boss_spawned_states[tier - 1] = true
	if tier == 6:
		final_boss_spawned = true
		
	var map_name = Global.selected_map
	var b_name = ""
	var b_color = Color.MAGENTA
	var b_hp = 500.0 * tier
	var b_speed = 80.0 + (tier * 5.0)
	var b_damage = 15.0 + (tier * 4.0)
	var b_xp = 500 * tier
	
	if map_name == "grasslands":
		match tier:
			1:
				b_name = "킹 슬라임 (King Slime)"
				b_color = Color.CORNFLOWER_BLUE
				b_hp = 400.0
			2:
				b_name = "거대 고블린 도적 (Giant Goblin)"
				b_color = Color.DARK_GREEN
				b_hp = 900.0
			3:
				b_name = "숲의 고대 정령 (Treant)"
				b_color = Color.DARK_OLIVE_GREEN
				b_hp = 1600.0
			4:
				b_name = "알파 울프 (Alpha Wolf)"
				b_color = Color.SLATE_GRAY
				b_hp = 2500.0
			5:
				b_name = "고르곤 (Gorgon)"
				b_color = Color.DARK_SLATE_BLUE
				b_hp = 4000.0
			6:
				b_name = "초원의 키메라 (Chimera)"
				b_color = Color.DARK_MAGENTA
				b_hp = 7000.0
	elif map_name == "desert":
		match tier:
			1:
				b_name = "거대 선인장 (Cactus King)"
				b_color = Color.YELLOW_GREEN
				b_hp = 500.0
			2:
				b_name = "모래 벌레 (Sand Worm)"
				b_color = Color.BURLYWOOD
				b_hp = 1100.0
			3:
				b_name = "아누비스 미라 (Anubis Mummy)"
				b_color = Color.DARK_GOLDENROD
				b_hp = 1800.0
			4:
				b_name = "사막의 스핑크스 (Sphinx)"
				b_color = Color.GOLD
				b_hp = 2800.0
			5:
				b_name = "갈고리 전갈 왕 (Scorpion King)"
				b_color = Color.DARK_RED
				b_hp = 4500.0
			6:
				b_name = "모래 불꽃 이프리트 (Efreet)"
				b_color = Color.ORANGE_RED
				b_hp = 8000.0
	else:
		match tier:
			1:
				b_name = "마그마 큐브 (Magma Cube)"
				b_color = Color.ORANGE
				b_hp = 600.0
			2:
				b_name = "용암 바실리스크 (Basilisk)"
				b_color = Color.CRIMSON
				b_hp = 1300.0
			3:
				b_name = "화염 정령 (Fire Elemental)"
				b_color = Color.RED
				b_hp = 2100.0
			4:
				b_name = "지옥 벌레 (Infernal Wyrm)"
				b_color = Color.DARK_ORANGE
				b_hp = 3200.0
			5:
				b_name = "심연의 악마 장군 (Demon General)"
				b_color = Color.PURPLE
				b_hp = 5000.0
			6:
				b_name = "화산룡 로드 (Dragon Lord)"
				b_color = Color.BLACK
				b_hp = 10000.0

	var map_mult = Global.map_presets[Global.selected_map]["difficulty_multiplier"]
	var diff_mult = Global.difficulty_multipliers[Global.selected_difficulty]
	var total_mult = map_mult * diff_mult
	
	b_hp *= total_mult
	b_damage *= total_mult

	var angle = randf_range(0.0, PI * 2.0)
	var spawn_pos = player.global_position + Vector2(cos(angle), sin(angle)) * 500.0
	
	var enemy_script = load("res://scripts/enemy.gd")
	if enemy_script:
		var enemy = CharacterBody2D.new()
		enemy.set_script(enemy_script)
		enemy.name = "Boss_" + str(tier)
		
		enemy.is_boss = true
		enemy.boss_name = b_name
		enemy.boss_tier = tier
		enemy.map_type = map_name
		enemy.max_hp = b_hp
		enemy.speed = b_speed
		enemy.damage = b_damage
		enemy.xp_reward = b_xp
		enemy.enemy_color = b_color
		
		enemy.global_position = spawn_pos
		
		if tier == 6:
			final_boss_node = enemy
			
		get_parent().call_deferred("add_child", enemy)
		print("Spawned Boss Tier ", tier, ": ", b_name)
