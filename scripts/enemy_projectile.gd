extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 300.0
var damage: float = 10.0
var lifetime: float = 4.0
var color: Color = Color.ORANGE
var custom_scale: Vector2 = Vector2(1.0, 1.0)
var tracking_player: bool = false

func setup(dir: Vector2, spd: float, dmg: float, col: Color = Color.ORANGE, life: float = 4.0, scale: Vector2 = Vector2(1.0, 1.0)):
	direction = dir.normalized()
	speed = spd
	damage = dmg
	color = col
	lifetime = life
	custom_scale = scale

func _ready():
	collision_layer = 0
	collision_mask = 1 # Detect Player
	
	var rect = ColorRect.new()
	rect.size = Vector2(10, 10) * custom_scale
	rect.position = -rect.size / 2
	rect.color = color
	add_child(rect)
	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 5.0 * ((custom_scale.x + custom_scale.y) / 2.0)
	col.shape = shape
	add_child(col)
	
	connect("body_entered", _on_body_entered)
	
	var timer = get_tree().create_timer(lifetime)
	timer.connect("timeout", queue_free)

func _process(delta):
	if tracking_player:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			var player = players[0]
			if is_instance_valid(player) and player.current_hp > 0:
				var target_dir = (player.global_position - global_position).normalized()
				direction = direction.lerp(target_dir, 2.5 * delta).normalized()
				
	global_position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("Player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
