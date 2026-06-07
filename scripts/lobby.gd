extends Control

# Track selected options
var selected_char: String = "knight"
var selected_map: String = "grasslands"
var selected_difficulty: String = "normal"
var infinite_mode: bool = false

# Panels
@onready var title_panel = $TitlePanel
@onready var setup_panel = $SetupPanel

# Setup buttons
@onready var knight_btn = $SetupPanel/CharSection/KnightBtn
@onready var wizard_btn = $SetupPanel/CharSection/WizardBtn

@onready var grasslands_btn = $SetupPanel/MapSection/GrasslandsBtn
@onready var desert_btn = $SetupPanel/MapSection/DesertBtn
@onready var volcano_btn = $SetupPanel/MapSection/VolcanoBtn

@onready var easy_btn = $SetupPanel/ModeSection/EasyBtn
@onready var normal_btn = $SetupPanel/ModeSection/NormalBtn
@onready var hard_btn = $SetupPanel/ModeSection/HardBtn

@onready var survival_btn = $SetupPanel/ModeSection/SurvivalBtn
@onready var infinite_btn = $SetupPanel/ModeSection/InfiniteBtn

@onready var start_btn = $SetupPanel/StartBtn
@onready var play_btn = $TitlePanel/PlayBtn

func _ready():
	title_panel.show()
	setup_panel.hide()
	
	play_btn.pressed.connect(_on_play_pressed)
	
	# Connect selections
	knight_btn.pressed.connect(func(): _select_char("knight"))
	wizard_btn.pressed.connect(func(): _select_char("wizard"))
	
	grasslands_btn.pressed.connect(func(): _select_map("grasslands"))
	desert_btn.pressed.connect(func(): _select_map("desert"))
	volcano_btn.pressed.connect(func(): _select_map("volcano"))
	
	easy_btn.pressed.connect(func(): _select_difficulty("easy"))
	normal_btn.pressed.connect(func(): _select_difficulty("normal"))
	hard_btn.pressed.connect(func(): _select_difficulty("hard"))
	
	survival_btn.pressed.connect(func(): _select_mode(false))
	infinite_btn.pressed.connect(func(): _select_mode(true))
	
	start_btn.pressed.connect(_on_start_pressed)
	
	# Initial highlights
	_update_ui_highlights()

func _on_play_pressed():
	title_panel.hide()
	setup_panel.show()

func _select_char(char_type: String):
	selected_char = char_type
	_update_ui_highlights()

func _select_map(map_type: String):
	selected_map = map_type
	_update_ui_highlights()

func _select_difficulty(diff: String):
	selected_difficulty = diff
	_update_ui_highlights()

func _select_mode(inf: bool):
	infinite_mode = inf
	_update_ui_highlights()

func _update_ui_highlights():
	# Helper to color active button
	var active_color = Color.GREEN
	var inactive_color = Color.WHITE
	
	# Characters
	knight_btn.modulate = active_color if selected_char == "knight" else inactive_color
	wizard_btn.modulate = active_color if selected_char == "wizard" else inactive_color
	
	# Maps
	grasslands_btn.modulate = active_color if selected_map == "grasslands" else inactive_color
	desert_btn.modulate = active_color if selected_map == "desert" else inactive_color
	volcano_btn.modulate = active_color if selected_map == "volcano" else inactive_color
	
	# Difficulty
	easy_btn.modulate = active_color if selected_difficulty == "easy" else inactive_color
	normal_btn.modulate = active_color if selected_difficulty == "normal" else inactive_color
	hard_btn.modulate = active_color if selected_difficulty == "hard" else inactive_color
	
	# Mode
	survival_btn.modulate = active_color if not infinite_mode else inactive_color
	infinite_btn.modulate = active_color if infinite_mode else inactive_color

func _on_start_pressed():
	Global.start_game(selected_char, selected_map, selected_difficulty, infinite_mode)
