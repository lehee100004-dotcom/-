extends Node2D

class_name Weapon

var weapon_name: String = "Base Weapon"
var base_damage: float = 10.0
var base_cooldown: float = 1.5
var base_speed: float = 200.0

var level: int = 1
var max_level: int = 5

var current_damage: float
var current_cooldown: float
var current_speed: float
var cooldown_timer: float = 0.0

var player: CharacterBody2D = null

func _ready():
	player = get_parent()
	update_stats()
	cooldown_timer = current_cooldown

func _process(delta):
	if not player or player.current_hp <= 0:
		return
		
	cooldown_timer -= delta
	if cooldown_timer <= 0:
		attack()
		cooldown_timer = current_cooldown

func attack():
	# To be overridden by subclasses
	pass

func upgrade():
	if level >= max_level:
		return
	level += 1
	update_stats()
	print(weapon_name + " upgraded to Level " + str(level))

func update_stats():
	current_damage = base_damage * (1.0 + (level - 1) * 0.25)
	current_cooldown = max(0.2, base_cooldown * (1.0 - (level - 1) * 0.1))
	current_speed = base_speed * (1.0 + (level - 1) * 0.1)

func get_damage() -> float:
	var mod = 1.0
	if player and "damage_modifier" in player:
		mod = player.damage_modifier
	return current_damage * mod

