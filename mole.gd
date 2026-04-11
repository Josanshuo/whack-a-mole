extends Area2D

signal whacked

@onready var mole_sprite = $MoleSprite
@onready var timer = $Timer
@onready var collision = $CollisionShape2D

var is_up = false
var tween : Tween
var cooldown_until = 0

static var frames_loaded = false
var current_style = 0
var display_time_multiplier = 1.0

func _get_audio() -> Node:
	# Walk up to find the AudioManager added by Main
	var root = get_tree().current_scene
	if root:
		for child in root.get_children():
			if child.get_script() and child.get_script().resource_path == "res://audio_manager.gd":
				return child
	return null

func can_spawn() -> bool:
	if is_up:
		return false
	if Time.get_ticks_msec() < cooldown_until:
		return false
	return true

func _ready():
	# Dynamically cache all 10 variant textures deeply into the shared SpriteFrames memory
	if not frames_loaded:
		var frames = mole_sprite.sprite_frames
		for i in range(10):
			var def_name = "default_" + str(i)
			var diz_name = "dizzy_" + str(i)
			
			if not frames.has_animation(def_name):
				frames.add_animation(def_name)
				frames.add_frame(def_name, load("res://assets/mole_" + str(i) + ".png"))
				
			if not frames.has_animation(diz_name):
				frames.add_animation(diz_name)
				frames.add_frame(diz_name, load("res://assets/mole_dizzy_" + str(i) + ".png"))

		frames_loaded = true

	# Make the material unique so each mole animates independently
	mole_sprite.material = mole_sprite.material.duplicate()
	mole_sprite.play("default_0")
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
		
		current_style = randi() % 10
		mole_sprite.play("default_" + str(current_style))
		
		# Animate popping out
		mole_sprite.material.set_shader_parameter("shift_y", 1.0)
		# TRANS_BACK provides a fun bouncy cartoon pop-up effect
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		# Play pop SFX
		var audio = _get_audio()
		if audio:
			audio.play_pop()
		
		# Stay up for a random time (including animation time)
		timer.wait_time = (randf_range(0.5, 1.5) + 0.3) * display_time_multiplier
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
		
		# Play whack SFX
		var audio = _get_audio()
		if audio:
			audio.play_whack()
		
		if tween:
			tween.kill()
		tween = create_tween()
		
		mole_sprite.play("dizzy_" + str(current_style))
		
		# INSTANT HIT STATUS: Flash red and squash down like a hammered cartoon
		mole_sprite.modulate = Color(1.0, 0.4, 0.4)
		tween.tween_property(mole_sprite, "scale", Vector2(0.3, 0.15), 0.05).set_ease(Tween.EASE_OUT)
		
		# Bounce back up slightly to show dizzy frame clearly
		tween.tween_property(mole_sprite, "scale", Vector2(0.25, 0.25), 0.1).set_ease(Tween.EASE_IN_OUT)
		
		# Linger dizzy style for half a second, then retreat very quickly
		tween.tween_property(mole_sprite.material, "shader_parameter/shift_y", 1.0, 0.15).set_delay(0.4).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(mole_sprite, "modulate", Color.WHITE, 0.1).set_delay(0.4)
