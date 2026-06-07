extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 400.0
var damage: float = 10.0
var lifetime: float = 3.0

func setup(dir: Vector2, spd: float, dmg: float):
	direction = dir.normalized()
	speed = spd;
	damage = dmg;

func _ready():
	# Collision setup
	collision_layer = 0
	collision_mask = 2 # Layers matching Enemy
	
	# Create small visual
	var rect = ColorRect.new()
	rect.size = Vector2(8, 8)
	rect.position = -rect.size / 2
	rect.color = Color.CYAN
	add_child(rect)
	
	# Create collider
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 4.0
	col.shape = shape
	add_child(col)
	
	# Connect hit
	connect("body_entered", _on_body_entered)
	
	# Lifetime timer
	var timer = get_tree().create_timer(lifetime)
	timer.connect("timeout", queue_free)

func _process(delta):
	global_position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("Enemy"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
