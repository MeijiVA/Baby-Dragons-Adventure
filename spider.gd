extends CharacterBody2D

@export var speed: float = 50.0
@export var patrol_distance: float = 500.0
@export var health: int = 3

var direction: int = -1
var start_x: float = 0.0


func _ready():
	start_x = position.x


func _physics_process(delta):
	position.x += speed * direction * delta

	if position.x >= start_x + patrol_distance:
		direction = -1

	elif position.x <= start_x - patrol_distance:
		direction = 1


func take_damage():
	health -= 1
	print("Spider hit! HP remaining: ", health)

	if health <= 0:
		print("Spider defeated!")
		queue_free()
