extends Node2D

static var high_score = 0

var score = 0
var time_left = 15.0
var game_over = false
var display_time_multiplier = 1.0

@onready var score_label = $UI/ScoreLabel
@onready var time_label = $UI/TimeLabel
@onready var game_over_label = $UI/GameOverLabel
@onready var game_timer = $GameTimer
@onready var spawn_timer = $SpawnTimer
@onready var moles_container = $Moles
@onready var hammer_sprite = $UI/HammerSprite
@onready var head_marker = $UI/HammerSprite/HeadMarker

var mole_scene = preload("res://Mole.tscn")
var moles = []
var markers = []
var striking = false
var replay_button: Button
var high_score_label: Label
var countdown_label: Label
var is_counting_down = true
var customization_ui: CanvasLayer
var sequence_tween: Tween
var is_mobile = false
var is_paused = false

var audio_manager: Node
var pause_menu: CanvasLayer
var bgm_toggle_btn: Button
var sfx_toggle_btn: Button

func _ready():
	game_timer.stop()
	spawn_timer.stop()
	
	is_mobile = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if is_mobile:
		hammer_sprite.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		
	# Collect marker nodes before instantiating to avoid modifying the child list we're iterating over
	for child in moles_container.get_children():
		if child is Marker2D:
			markers.append(child)

	# Instantiate moles at marker positions
	for marker in markers:
		var mole_instance = mole_scene.instantiate()
		mole_instance.position = marker.position
		moles_container.add_child(mole_instance)
		# Connect signal
		mole_instance.whacked.connect(_on_mole_whacked)
		moles.append(mole_instance)
		
	# Create high score label dynamically
	high_score_label = Label.new()
	high_score_label.add_theme_font_size_override("font_size", 32)
	high_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	high_score_label.size = Vector2(400, 50)
	var vp_size = get_viewport_rect().size
	high_score_label.position = Vector2(vp_size.x / 2.0 - 200, vp_size.y / 2.0 + 40)
	high_score_label.visible = false
	$UI.add_child(high_score_label)
	
	# Create replay button dynamically
	replay_button = Button.new()
	replay_button.text = "PLAY AGAIN"
	replay_button.add_theme_font_size_override("font_size", 48)
	replay_button.size = Vector2(300, 80)
	replay_button.position = Vector2(vp_size.x / 2.0 - 150, vp_size.y / 2.0 + 100)
	replay_button.visible = false
	replay_button.pressed.connect(_on_replay_pressed)
	$UI.add_child(replay_button)
		
	countdown_label = Label.new()
	countdown_label.add_theme_font_size_override("font_size", 120)
	countdown_label.add_theme_color_override("font_color", Color(1, 0.8, 0.2))
	countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	countdown_label.add_theme_constant_override("outline_size", 15)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.size = vp_size
	countdown_label.position = Vector2.ZERO
	countdown_label.pivot_offset = vp_size / 2.0
	$UI.add_child(countdown_label)
		
	# Instantiate Customization UI
	var ui_script = load("res://customization_ui.gd")
	if ui_script:
		customization_ui = ui_script.new()
		add_child(customization_ui)

	# Instantiate Audio Manager
	var audio_script = load("res://audio_manager.gd")
	if audio_script:
		audio_manager = audio_script.new()
		add_child(audio_manager)
		
	update_ui()
	_start_countdown_sequence()
	_build_pause_menu()

func _build_pause_menu():
	pause_menu = CanvasLayer.new()
	pause_menu.layer = 10
	pause_menu.visible = false
	add_child(pause_menu)
	
	var vp := get_viewport_rect().size
	var cx := vp.x / 2.0
	var btn_w := 300.0
	var btn_h := 65.0
	var start_y := vp.y * 0.42
	var gap := 78.0
	
	# Dimmed background
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.size = vp
	pause_menu.add_child(bg)
	
	# PAUSED label
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 80)
	title.add_theme_color_override("font_color", Color(1, 1, 0.3))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(vp.x, 100)
	title.position = Vector2(0, vp.y * 0.28)
	pause_menu.add_child(title)
	
	# Resume
	var resume_btn := _make_pause_btn("RESUME", cx, start_y, btn_w, btn_h)
	resume_btn.pressed.connect(_toggle_pause)
	pause_menu.add_child(resume_btn)
	
	# BGM toggle
	bgm_toggle_btn = _make_pause_btn("", cx, start_y + gap, btn_w, btn_h)
	bgm_toggle_btn.pressed.connect(_on_bgm_toggle_pressed)
	pause_menu.add_child(bgm_toggle_btn)
	
	# SFX toggle
	sfx_toggle_btn = _make_pause_btn("", cx, start_y + gap * 2, btn_w, btn_h)
	sfx_toggle_btn.pressed.connect(_on_sfx_toggle_pressed)
	pause_menu.add_child(sfx_toggle_btn)
	
	# Quit
	var quit_btn := _make_pause_btn("QUIT", cx, start_y + gap * 3, btn_w, btn_h)
	quit_btn.pressed.connect(func(): get_tree().quit())
	pause_menu.add_child(quit_btn)
	
	_update_audio_btn_labels()

func _make_pause_btn(label: String, cx: float, y: float, w: float, h: float) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.add_theme_font_size_override("font_size", 40)
	btn.size = Vector2(w, h)
	btn.position = Vector2(cx - w / 2.0, y)
	return btn

func _update_audio_btn_labels():
	if not audio_manager:
		return
	bgm_toggle_btn.text = "BGM: " + ("ON" if audio_manager.bgm_enabled else "OFF")
	sfx_toggle_btn.text = "SFX: " + ("ON" if audio_manager.sfx_enabled else "OFF")

func _on_bgm_toggle_pressed():
	if audio_manager:
		audio_manager.toggle_bgm()
		# Only start playing if the game is actively running (not paused)
		if audio_manager.bgm_enabled and not is_paused:
			audio_manager.play_bgm()
		_update_audio_btn_labels()

func _on_sfx_toggle_pressed():
	if audio_manager:
		audio_manager.toggle_sfx()
		_update_audio_btn_labels()

func _toggle_pause():
	if game_over:
		return
	is_paused = !is_paused
	pause_menu.visible = is_paused
	if is_paused:
		# During countdown: kill the tween so it freezes cleanly
		if is_counting_down and sequence_tween:
			sequence_tween.kill()
		spawn_timer.stop()
		if not is_mobile:
			hammer_sprite.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if audio_manager:
			audio_manager.stop_bgm()
	else:
		# Resuming during countdown: restart from "3" and restore hammer
		if is_counting_down:
			if not is_mobile:
				hammer_sprite.visible = true
				Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
			_start_countdown_sequence()
		else:
			spawn_timer.start()
			if not is_mobile:
				hammer_sprite.visible = true
				Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
			if audio_manager:
				audio_manager.play_bgm()

func _start_countdown_sequence():
	if sequence_tween:
		sequence_tween.kill()
	
	sequence_tween = create_tween()
	sequence_tween.tween_callback(func(): _show_countdown_text("3"); if audio_manager: audio_manager.play_tick())
	sequence_tween.tween_interval(1.0)
	sequence_tween.tween_callback(func(): _show_countdown_text("2"); if audio_manager: audio_manager.play_tick())
	sequence_tween.tween_interval(1.0)
	sequence_tween.tween_callback(func(): _show_countdown_text("1"); if audio_manager: audio_manager.play_tick())
	sequence_tween.tween_interval(1.0)
	sequence_tween.tween_callback(func(): _show_countdown_text("GO!"); if audio_manager: audio_manager.play_go())
	sequence_tween.tween_interval(0.8)
	sequence_tween.tween_callback(_on_countdown_finished)

func _show_countdown_text(text: String):
	countdown_label.text = text
	countdown_label.scale = Vector2(0.5, 0.5)
	var tween = create_tween()
	tween.tween_property(countdown_label, "scale", Vector2(1.2, 1.2), 0.5).set_trans(Tween.TRANS_SPRING).set_ease(Tween.EASE_OUT)

func restart_game():
	score = 0
	time_left = 15.0
	game_over = false
	display_time_multiplier = 1.0
	is_counting_down = true
	
	high_score_label.visible = false
	replay_button.visible = false
	game_over_label.visible = false
	countdown_label.visible = true
	time_label.text = "Time: 15.0"
	spawn_timer.stop()
	game_timer.stop()
	
	for mole in moles:
		mole.go_down()
		mole.display_time_multiplier = display_time_multiplier
		
	update_ui()
	_start_countdown_sequence()

func _on_countdown_finished():
	countdown_label.visible = false
	is_counting_down = false
	spawn_timer.start()
	if audio_manager:
		audio_manager.play_bgm()

func _on_replay_pressed():
	get_tree().reload_current_scene()

func _process(delta):
	if not is_mobile:
		hammer_sprite.global_position = get_global_mouse_position()
	if not game_over and not is_counting_down and not is_paused:
		time_left -= delta
		if time_left <= 0:
			time_left = 0
			_on_game_timer_timeout()
		time_label.text = "Time: %.1f" % time_left

func _input(event):
	# ESC toggles pause (ignored during countdown and game over)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		return
	
	if is_counting_down or is_paused:
		return
		
	var is_click = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var is_touch = event is InputEventScreenTouch and event.pressed
	
	if is_click or is_touch:
		if not striking:
			striking = true
			
			if is_mobile:
				_check_hits(get_global_mouse_position())
				get_tree().create_timer(0.15).timeout.connect(func(): striking = false)
			else:
				var tween = create_tween()
				tween.tween_property(hammer_sprite, "rotation_degrees", -45.0, 0.05).set_ease(Tween.EASE_IN)
				tween.parallel().tween_property(hammer_sprite, "scale", Vector2(0.85, 0.85), 0.05).set_ease(Tween.EASE_IN)
				
				tween.tween_callback(func(): _check_hits(head_marker.global_position))
				
				tween.tween_property(hammer_sprite, "rotation_degrees", 0.0, 0.1).set_ease(Tween.EASE_OUT).set_delay(0.05)
				tween.parallel().tween_property(hammer_sprite, "scale", Vector2(1.0, 1.0), 0.1).set_ease(Tween.EASE_OUT).set_delay(0.05)
				tween.finished.connect(func(): striking = false)

func _check_hits(hit_pos):
	var hit_something := false
	for mole in moles:
		if mole.is_up:
			var local_hit = mole.to_local(hit_pos)
			# Rect2(x, y, width, height) expanding upwards to cover the head/hat and horizontally to cover the body
			if Rect2(-80, -140, 160, 170).has_point(local_hit):
				mole.hit()
				hit_something = true
				break
	if not hit_something and audio_manager:
		audio_manager.play_miss()

func _on_mole_whacked():
	if not game_over:
		score += 10
		time_left = min(time_left + 1.0, 15.0)
		display_time_multiplier *= 0.95
		for mole in moles:
			mole.display_time_multiplier = display_time_multiplier
		update_ui()

func update_ui():
	score_label.text = "Score: " + str(score)
	time_label.text = "Time: %.1f" % time_left

func _on_spawn_timer_timeout():
	if not game_over and moles.size() > 0:
		# Pick a random mole
		var hidden_moles = []
		for mole in moles:
			if mole.can_spawn():
				hidden_moles.append(mole)
		
		if hidden_moles.size() > 0:
			var random_index = randi() % hidden_moles.size()
			var chosen_mole = hidden_moles[random_index]
			chosen_mole.pop_up()
			
		# Randomize next spawn time a bit
		spawn_timer.wait_time = randf_range(0.5, 1.5)
		spawn_timer.start()

func _on_game_timer_timeout():
	game_over = true
	spawn_timer.stop()
	time_label.text = "Time: 0.0"
	game_over_label.visible = true
	if audio_manager:
		audio_manager.play_game_over()
	
	if score > high_score:
		high_score = score
		
	high_score_label.text = "High Score: " + str(high_score)
	high_score_label.visible = true
	
	# Show replay button and restore native mouse pointer
	replay_button.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hammer_sprite.visible = false
	
	# Hide all moles
	for mole in moles:
		mole.go_down()
