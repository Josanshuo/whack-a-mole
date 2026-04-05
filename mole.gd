extends Area2D

signal whacked

@onready var mole_sprite = $MoleSprite
@onready var timer = $Timer
@onready var collision = $CollisionShape2D

var is_up = false
var tween : Tween

func _ready():
	# Make the material unique so each mole animates independently
	mole_sprite.material = mole_sprite.material.duplicate()
	# Hide the mole initially by pushing its texture down below the cut line
	mole_sprite.material.set_shader_parameter("shift_y", 1.0)
	collision.disabled = true

func pop_up():
	if not is_up:
		is_up = true
		collision.disabled = false
		
		if tween:
			tween.kill()
		tween = create_tween()
		
		# Animate popping out
		mole_sprite.material.set_shader_parameter("shift_y", 1.0)
		# TRANS_BACK provides a fun bouncy cartoon pop-up effect
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		# Stay up for a random time (including animation time)
		timer.wait_time = randf_range(0.5, 1.5) + 0.3
		timer.start()

func go_down(hit = false):
	if is_up:
		is_up = false
		collision.disabled = true
		
		if tween:
			tween.kill()
		tween = create_tween()
		
		# Animate going back down (faster if hit)
		var duration = 0.1 if hit else 0.3
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _on_timer_timeout():
	go_down(false)

func _on_input_event(viewport, event, shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_up:
			emit_signal("whacked")
			go_down(true)
