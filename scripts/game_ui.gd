extends CanvasLayer

@onready var timer_label = $HUD/TimerLabel
@onready var hp_bar = $HUD/HPBar
@onready var hp_label = $HUD/HPLabel
@onready var xp_bar = $HUD/XPBar
@onready var level_label = $HUD/LevelLabel

@onready var level_up_panel = $LevelUpPanel
@onready var card1_btn = $LevelUpPanel/Card1
@onready var card2_btn = $LevelUpPanel/Card2
@onready var card3_btn = $LevelUpPanel/Card3

@onready var game_over_panel = $GameOverPanel
@onready var retry_btn = $GameOverPanel/RetryBtn
@onready var menu_btn1 = $GameOverPanel/MenuBtn

@onready var victory_panel = $VictoryPanel
@onready var menu_btn2 = $VictoryPanel/MenuBtn

var player: CharacterBody2D = null
var ammo_label: Label = null

enum UpgradeType { WEAPON, MAX_HP, SPEED, HEAL, SHIELD, PET, MAGNET, DAMAGE }
var current_options = []

func _ready():
	process_mode = PROCESS_MODE_ALWAYS # Run even when game is paused
	
	# Initial panel states
	level_up_panel.hide()
	game_over_panel.hide()
	victory_panel.hide()
	
	# Connect screens buttons
	retry_btn.pressed.connect(_on_retry_pressed)
	menu_btn1.pressed.connect(_on_menu_pressed)
	menu_btn2.pressed.connect(_on_menu_pressed)
	
	# Connect card buttons
	card1_btn.pressed.connect(_on_card_pressed.bind(0))
	card2_btn.pressed.connect(_on_card_pressed.bind(1))
	card3_btn.pressed.connect(_on_card_pressed.bind(2))
	
	# Enable word wrapping and override font size to fit long descriptions
	card1_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card2_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card3_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card1_btn.add_theme_font_size_override("font_size", 12)
	card2_btn.add_theme_font_size_override("font_size", 12)
	card3_btn.add_theme_font_size_override("font_size", 12)
	
	# Create Ammo Label dynamically
	var hud = $HUD
	if hud:
		ammo_label = Label.new()
		ammo_label.name = "AmmoLabel"
		hud.add_child(ammo_label)
		
		# Setup layout
		ammo_label.anchors_preset = Control.PRESET_TOP_RIGHT
		ammo_label.anchor_left = 1.0
		ammo_label.anchor_top = 0.0
		ammo_label.anchor_right = 1.0
		ammo_label.anchor_bottom = 0.0
		
		ammo_label.offset_left = -220
		ammo_label.offset_top = 30
		ammo_label.offset_right = -20
		ammo_label.offset_bottom = 70
		
		ammo_label.add_theme_font_size_override("font_size", 20)
		ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ammo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ammo_label.add_theme_color_override("font_outline_color", Color.BLACK)
		ammo_label.add_theme_constant_override("outline_size", 4)
		ammo_label.hide()
	
	# Find player
	call_deferred("connect_player_signals")

func connect_player_signals():
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		player = players[0]
		player.hp_changed.connect(_on_player_hp_changed)
		player.xp_changed.connect(_on_player_xp_changed)
		player.level_up.connect(_on_player_level_up)
		
		# Set initial UI values
		_on_player_hp_changed(player.current_hp, player.max_hp)
		_on_player_xp_changed(player.xp, player.xp_needed)
		level_label.text = "Lv. " + str(player.level)

func _process(_delta):
	# Update Timer
	if Global.current_state == Global.GameState.PLAYING and not get_tree().paused:
		var time = Global.survival_time
		var minutes = int(time / 60)
		var seconds = int(time) % 60
		timer_label.text = "%02d:%02d" % [minutes, seconds]
		
	# Game state check (GameOver/Victory display)
	if Global.current_state == Global.GameState.GAME_OVER and not game_over_panel.visible:
		game_over_panel.show()
	elif Global.current_state == Global.GameState.VICTORY and not victory_panel.visible:
		victory_panel.show()

	# Update Ammo HUD
	if is_instance_valid(player) and is_instance_valid(ammo_label):
		var weapon = player.active_weapon
		if weapon and "max_ammo" in weapon:
			if weapon.is_reloading:
				ammo_label.text = "재장전 중..."
				var pulse = 0.5 + sin(Time.get_ticks_msec() * 0.01) * 0.5
				ammo_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3, pulse))
			else:
				ammo_label.text = "탄약: %d / %d" % [weapon.current_ammo, weapon.max_ammo]
				ammo_label.add_theme_color_override("font_color", Color.WHITE)
			ammo_label.show()
		else:
			ammo_label.hide()

func _on_player_hp_changed(current, max_hp):
	hp_bar.max_value = max_hp
	hp_bar.value = current
	hp_label.text = str(ceil(current)) + " / " + str(ceil(max_hp))

func _on_player_xp_changed(current, needed):
	xp_bar.max_value = needed
	xp_bar.value = current

func _on_player_level_up(new_level):
	level_label.text = "Lv. " + str(new_level)
	trigger_level_up_screen()

func trigger_level_up_screen():
	get_tree().paused = true
	generate_upgrades()
	level_up_panel.show()

func generate_upgrades():
	current_options.clear()
	var pool = []
	
	# Option 1: Weapon Upgrade
	if player and player.active_weapon and player.active_weapon.level < player.active_weapon.max_level:
		var w_name = player.active_weapon.weapon_name
		var cur_lvl = player.active_weapon.level
		pool.append({
			"type": UpgradeType.WEAPON,
			"desc": "무기 [%s] 강화\n(Lv. %d -> %d)" % [w_name, cur_lvl, cur_lvl + 1]
		})
		
	# Option 2: Max HP Upgrade
	pool.append({
		"type": UpgradeType.MAX_HP,
		"desc": "최대 체력 증가\n(+20%)"
	})
	
	# Option 3: Speed Upgrade
	pool.append({
		"type": UpgradeType.SPEED,
		"desc": "이동 속도 증가\n(+10%)"
	})
	
	# Option 4: Heal
	pool.append({
		"type": UpgradeType.HEAL,
		"desc": "체력 회복\n(최대 체력의 50% 회복)"
	})

	# Option 5: Shield Upgrade (5-Stage Structure)
	if player and player.shield_level < 5:
		var s_desc = ""
		var s_lvl = player.shield_level
		if s_lvl == 0:
			s_desc = "보호막 획득\n[1단계: 마나 쉴드]\n효과: 플레이어를 감싸는 얇은 막이 생성되어 적의 공격을 1회 방어합니다. 깨지면 일정 시간(쿨타임) 후 다시 생성됩니다."
		elif s_lvl == 1:
			s_desc = "보호막 강화\n[2단계: 반발의 방벽]\n효과: 공격을 1회 방어하며, 보호막이 깨질 때 주변의 적들을 뒤로 가볍게 밀쳐냅니다(넉백)."
		elif s_lvl == 2:
			s_desc = "보호막 강화\n[3단계: 재생의 오라]\n효과: 보호막의 최대 방어 횟수가 2회로 늘어나고, 깨진 후 다시 생성되는 쿨타임이 확연히 짧아집니다."
		elif s_lvl == 3:
			s_desc = "보호막 강화\n[4단계: 가시 돋친 방패]\n효과: 방어 횟수가 유지되며, 적이 보호막에 부딪힐 때마다 적에게 반사 데미지를 줍니다."
		elif s_lvl == 4:
			s_desc = "보호막 강화\n[5단계: 절대 영역 (MAX)]\n효과: 최대 방어 횟수가 3회로 늘어납니다. 보호막이 완전히 다 깨지는 순간 주변에 거대한 폭발을 일으켜 적들을 쓸어버리고, 플레이어에게 짧은 무적 시간을 부여합니다."
			
		pool.append({
			"type": UpgradeType.SHIELD,
			"desc": s_desc
		})
			
	# Option 6: Pet Upgrade (5-Stage Dragon Pet)
	if player and player.pet_level < 5:
		var p_desc = ""
		var p_lvl = player.pet_level
		if p_lvl == 0:
			p_desc = "드래곤 펫 획득\n[1단계: 드래곤의 알]\n효과: 플레이어 주변을 통통 튀어 다니며 부딪히는 적에게 가벼운 물리 데미지를 줍니다.\n비주얼: 귀여운 알 모양"
		elif p_lvl == 1:
			p_desc = "드래곤 펫 진화\n[2단계: 해치 (해칭 드래곤)]\n효과: 알에서 깨어나 뒤를 졸졸 따라다닙니다. 가장 가까운 적 하나에게 작은 불씨를 뱉어 원거리 공격을 합니다.\n비주얼: 아기 드래곤 모양"
		elif p_lvl == 2:
			p_desc = "드래곤 펫 진화\n[3단계: 해링 (성장기 드래곤)]\n효과: 덩치가 커지고 날개가 돋아납니다. 일직선상의 적들을 관통하는 소형 화염구를 발사합니다.\n비주얼: 날아다니는 모습"
		elif p_lvl == 3:
			p_desc = "드래곤 펫 진화\n[4단계: 드래곤 레비아탄]\n효과: 화염구의 크기와 속도가 대폭 증가하고, 적중 시 주변에 폭발 데미지를 줍니다. 정수 수집 범위가 늘어납니다.\n비주얼: 거대해진 몸집"
		elif p_lvl == 4:
			p_desc = "드래곤 펫 진화\n[5단계: 에인션트 드래곤 (고대룡) (MAX)]\n효과: 펫의 최종 형태. 일정 주기마다 거대한 화염 브레스를 뿜어 라인을 통째로 지워버립니다.\n비주얼: 아우라 및 화면 진동 연출"
			
		pool.append({
			"type": UpgradeType.PET,
			"desc": p_desc
		})
			
	# Option 7: Magnet Range
	pool.append({
		"type": UpgradeType.MAGNET,
		"desc": "끌어당김 범위 증가\n(자석 범위 +25%)"
	})
	
	# Option 8: Damage Boost
	pool.append({
		"type": UpgradeType.DAMAGE,
		"desc": "피해량 증폭\n(전체 무기 공격력 +20%)"
	})

	# Pick 3 random options
	pool.shuffle()
	for i in range(min(3, pool.size())):
		current_options.append(pool[i])
		
	# Fallback if too few options
	while current_options.size() < 3:
		current_options.append({
			"type": UpgradeType.HEAL,
			"desc": "체력 회복\n(최대 체력의 50% 회복)"
		})
		
	# Apply texts to cards
	card1_btn.text = current_options[0]["desc"]
	card2_btn.text = current_options[1]["desc"]
	card3_btn.text = current_options[2]["desc"]

func _on_card_pressed(index: int):
	var option = current_options[index]
	match option["type"]:
		UpgradeType.WEAPON:
			player.upgrade_weapon()
		UpgradeType.MAX_HP:
			player.upgrade_max_hp(0.20)
		UpgradeType.SPEED:
			player.upgrade_speed(0.10)
		UpgradeType.HEAL:
			player.heal(player.max_hp * 0.50)
		UpgradeType.SHIELD:
			player.upgrade_shield()
		UpgradeType.PET:
			player.upgrade_pet()
		UpgradeType.MAGNET:
			player.upgrade_magnet(0.25)
		UpgradeType.DAMAGE:
			player.upgrade_damage(0.20)
			
	level_up_panel.hide()
	get_tree().paused = false

func _on_retry_pressed():
	get_tree().paused = false
	Global.start_game(Global.selected_character, Global.selected_map, Global.selected_difficulty, Global.infinite_mode)

func _on_menu_pressed():
	Global.return_to_lobby()
