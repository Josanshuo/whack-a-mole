extends Area2D

signal whacked

@onready var mole_sprite = $MoleSprite
@onready var timer = $Timer
@onready var collision = $CollisionShape2D

var is_up = false
var tween : Tween
var cooldown_until = 0

func can_spawn() -> bool:
	if is_up:
		return false
	if Time.get_ticks_msec() < cooldown_until:
		return false
	return true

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

func go_down():
	if is_up:
		is_up = false
		# collision isn't strict anymore since we dropped area checking, but good for state tracking
		
		if tween:
			tween.kill()
		tween = create_tween()
		
		# Animate gently going back down normally
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _on_timer_timeout():
	go_down()

func hit():
	if is_up:
		is_up = false
		cooldown_until = Time.get_ticks_msec() + 2500
		emit_signal("whacked")
		
		if tween:
			tween.kill()
		tween = create_tween()
		
		# INSTANT HIT STATUS: Flash red and squash down like a hammered cartoon
		mole_sprite.modulate = Color(1.0, 0.4, 0.4)
		tween.tween_property(mole_sprite, "scale", Vector2(0.3, 0.15), 0.05).set_ease(Tween.EASE_OUT)
		
		# Linger slightly, then retreat very quickly and fade back to normal color
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 1.0, 0.1).set_delay(0.1).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(mole_sprite, "modulate", Color.WHITE, 0.1).set_delay(0.1)
		
		# Restore proper scale while it's hidden under the hole
		tween.tween_callback(func(): mole_sprite.scale = Vector2(0.25, 0.25))
