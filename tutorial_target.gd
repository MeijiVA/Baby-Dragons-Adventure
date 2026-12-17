extends Area2D
## A practice bullseye for the tutorial. It takes hits from Baby Dragon's milk
## shots and melee swings exactly like an enemy hitbox (collision layer 2) and
## reports who hit it and how hard so the tutorial can check the lesson.

signal hit_taken(damage: int, from_melee: bool)
signal destroyed

@export var max_hp := 1
var hp := 1
var flash := 0.0
var _dead := false


func _ready() -> void:
	hp = max_hp
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("tutorial_targets")
	z_index = 2
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	queue_redraw()


func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()


## Called by milk shots with (damage) and by Baby Dragon's melee with
## (damage, true), matching enemy hitboxes.
func take_hit(damage: int = 1, from_melee: bool = false) -> void:
	if _dead:
		return
	var applied := maxi(1, damage)
	hp -= applied
	flash = 0.18
	hit_taken.emit(applied, from_melee)
	if hp <= 0:
		_dead = true
		collision_layer = 0
		set_deferred("monitorable", false)
		destroyed.emit()
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.35, 0.35), 0.10)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.16)
		tween.tween_callback(queue_free)
		return
	queue_redraw()


func _draw() -> void:
	# Painted post and rings: a chunky bullseye that reads on any backdrop.
	draw_rect(Rect2(-6.0, 0.0, 12.0, 62.0), Color(0.45, 0.30, 0.17, 1.0))
	draw_rect(Rect2(-24.0, 56.0, 48.0, 8.0), Color(0.32, 0.21, 0.12, 1.0))
	draw_circle(Vector2.ZERO, 30.0, Color(0.10, 0.07, 0.05, 1.0))
	draw_circle(Vector2.ZERO, 26.0, Color(0.93, 0.90, 0.82, 1.0))
	draw_circle(Vector2.ZERO, 19.0, Color(0.82, 0.16, 0.12, 1.0))
	draw_circle(Vector2.ZERO, 11.0, Color(0.96, 0.93, 0.85, 1.0))
	draw_circle(Vector2.ZERO, 5.0, Color(0.82, 0.16, 0.12, 1.0))
	if flash > 0.0:
		draw_circle(Vector2.ZERO, 30.0, Color(1.0, 1.0, 0.85, clampf(flash * 3.5, 0.0, 0.8)))
