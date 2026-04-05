extends Area2D

signal whacked

@onready var mole_sprite = $MoleSprite
@onready var timer = $Timer
@onready var collision = $CollisionShape2D

var is_up = false

func _ready():
	# Hide the mole initially
	mole_sprite.visible = false
	collision.disabled = true

func pop_up():
	if not is_up:
		is_up = true
		mole_sprite.visible = true
		collision.disabled = false
		# Stay up for a random time
		timer.wait_time = randf_range(0.5, 1.5)
		timer.start()

func go_down():
	if is_up:
		is_up = false
		mole_sprite.visible = false
		collision.disabled = true

func _on_timer_timeout():
	go_down()

func _on_input_event(viewport, event, shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_up:
			emit_signal("whacked")
			go_down()
