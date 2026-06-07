extends Node

# Global Singleton (Autoload as "Global")

enum GameState { LOBBY, PLAYING, GAME_OVER, VICTORY }

var current_state: GameState = GameState.LOBBY
var selected_character: String = "knight"
var selected_map: String = "grasslands" # "grasslands", "desert", "volcano"
var selected_difficulty: String = "normal" # "easy", "normal", "hard"
var infinite_mode: bool = false # false = 30m survival, true = infinite

var survival_time: float = 0.0
var max_survival_time: float = 1800.0 # 30 mins (1800s)

# Character presets
var character_presets = {
	"knight": {
		"name": "기사 (Knight)",
		"max_health": 150.0,
		"speed": 250.0,
		"color": Color.RED,
		"description": "높은 체력과 함께 주변을 도는 회전 검(Melee)을 사용하는 전사"
	},
	"wizard": {
		"name": "마법사 (Wizard)",
		"max_health": 80.0,
		"speed": 300.0,
		"color": Color.CYAN,
		"description": "체력은 낮지만 가장 가까운 적에게 자동 유도 번개를 쏘는 마법사"
	}
}

# Map presets
var map_presets = {
	"grasslands": {
		"name": "초원 (Grasslands)",
		"difficulty_multiplier": 1.0,
		"bg_color": Color(0.1, 0.25, 0.1, 1.0),
		"obstacle_color": Color.FOREST_GREEN,
		"obstacle_count": 25,
		"description": "평이한 난이도. 나무 장애물들이 흩어져 있습니다."
	},
	"desert": {
		"name": "사막 (Desert)",
		"difficulty_multiplier": 1.25,
		"bg_color": Color(0.35, 0.3, 0.15, 1.0),
		"obstacle_color": Color.GOLDENROD,
		"obstacle_count": 35,
		"description": "중간 난이도. 몬스터들의 속도가 빨라지며 선인장들이 있습니다."
	},
	"volcano": {
		"name": "화산 (Volcano)",
		"difficulty_multiplier": 1.6,
		"bg_color": Color(0.15, 0.1, 0.1, 1.0),
		"obstacle_color": Color.ORANGE_RED, # Lava pools
		"obstacle_count": 20,
		"description": "매우 어려운 난이도. 밟으면 데미지를 주는 용암 웅덩이가 스폰됩니다."
	}
}

# Difficulty presets
var difficulty_multipliers = {
	"easy": 0.7,
	"normal": 1.0,
	"hard": 1.5
}

func _ready():
	setup_input_map()

func setup_input_map():
	var actions = {
		"move_left": [KEY_LEFT, KEY_A],
		"move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_UP, KEY_W],
		"move_down": [KEY_DOWN, KEY_S],
		"click": [MOUSE_BUTTON_LEFT]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in actions[action]:
				if action == "click":
					var ev = InputEventMouseButton.new()
					ev.button_index = key
					InputMap.action_add_event(action, ev)
				else:
					var ev = InputEventKey.new()
					ev.physical_keycode = key
					InputMap.action_add_event(action, ev)

func start_game(char_type: String, map_type: String, diff: String, infinite: bool):
	selected_character = char_type
	selected_map = map_type
	selected_difficulty = diff
	infinite_mode = infinite
	
	current_state = GameState.PLAYING
	survival_time = 0.0
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func trigger_game_over():
	current_state = GameState.GAME_OVER
	get_tree().paused = true

func trigger_victory():
	current_state = GameState.VICTORY
	get_tree().paused = true

func return_to_lobby():
	get_tree().paused = false
	current_state = GameState.LOBBY
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
