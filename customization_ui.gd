extends CanvasLayer

var bg_panel: Panel
var container: GridContainer
var file_dialog: FileDialog

var slot_data = []
var current_slot_processing: int = -1
var target_type: String = "" # "normal" or "dizzy"

var CANVAS_WIDTH = 524
var CANVAS_HEIGHT = 775
var HOLE_BOTTOM_Y = 620

var root_control: Control

func _ready():
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # Run even when game paused
	
	for i in range(10):
		slot_data.append({"normal": "", "dizzy": "", "auto": false})
		
	# Setup UI structure
	root_control = Control.new()
	root_control.anchor_right = 1.0
	root_control.anchor_bottom = 1.0
	add_child(root_control)
	
	bg_panel = Panel.new()
	bg_panel.anchor_right = 1.0
	bg_panel.anchor_bottom = 1.0
	bg_panel.modulate = Color(0, 0, 0, 0.95)
	root_control.add_child(bg_panel)
	
	var scroll = ScrollContainer.new()
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_top = 100
	scroll.offset_bottom = -100
	root_control.add_child(scroll)
	
	container = GridContainer.new()
	container.columns = 5
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(container)
	
	var title = Label.new()
	title.text = "Custom Character Menu (Press CTRL+R to close)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	root_control.add_child(title)
	title.anchor_right = 1.0
	title.offset_top = 20
	
	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg; Image Files"])
	file_dialog.size = Vector2(800, 600)
	file_dialog.use_native_dialog = true
	file_dialog.file_selected.connect(_on_file_selected)
	add_child(file_dialog)
	
	for i in range(10):
		var slot_vbox = VBoxContainer.new()
		
		var lbl = Label.new()
		lbl.text = "Slot " + str(i)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_vbox.add_child(lbl)
		
		var hbox = HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		
		# Normal Preview
		var btn_n = TextureButton.new()
		btn_n.ignore_texture_size = true
		btn_n.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn_n.custom_minimum_size = Vector2(80, 120)
		var tex_n = get_parent().moles[0].mole_sprite.sprite_frames.get_frame_texture("default_" + str(i), 0)
		if tex_n: btn_n.texture_normal = tex_n
		btn_n.pressed.connect(_open_dialog.bind(i, "normal"))
		hbox.add_child(btn_n)
		
		# Dizzy Preview
		var btn_d = TextureButton.new()
		btn_d.ignore_texture_size = true
		btn_d.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn_d.custom_minimum_size = Vector2(80, 120)
		var tex_d = get_parent().moles[0].mole_sprite.sprite_frames.get_frame_texture("dizzy_" + str(i), 0)
		if tex_d: btn_d.texture_normal = tex_d
		btn_d.pressed.connect(_open_dialog.bind(i, "dizzy"))
		hbox.add_child(btn_d)
		
		slot_vbox.add_child(hbox)
		
		var chk_auto = CheckBox.new()
		chk_auto.text = "Auto Dizzy"
		chk_auto.button_pressed = false
		chk_auto.toggled.connect(func(toggled): 
			slot_data[i]["auto"] = toggled
			btn_d.disabled = toggled
			if toggled:
				btn_d.modulate = Color(0.5, 0.5, 0.5, 0.5)
			else:
				btn_d.modulate = Color(1, 1, 1, 1)
		)
		btn_d.disabled = false
		btn_d.modulate = Color(1, 1, 1, 1)
		slot_vbox.add_child(chk_auto)
		
		container.add_child(slot_vbox)
		
	# Global Bottom Bar
	var bottom_bar = HBoxContainer.new()
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -80
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 50)
	root_control.add_child(bottom_bar)
	
	var btn_cancel = Button.new()
	btn_cancel.text = "CANCEL"
	btn_cancel.add_theme_font_size_override("font_size", 30)
	btn_cancel.custom_minimum_size = Vector2(200, 60)
	btn_cancel.pressed.connect(_cancel)
	bottom_bar.add_child(btn_cancel)
	
	var btn_apply_all = Button.new()
	btn_apply_all.text = "APPLY ALL CHANGES"
	btn_apply_all.add_theme_font_size_override("font_size", 30)
	btn_apply_all.custom_minimum_size = Vector2(400, 60)
	btn_apply_all.pressed.connect(_apply_all)
	bottom_bar.add_child(btn_apply_all)

func _safe_load_texture(path: String) -> Texture2D:
	var img = Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	return null

func _open_dialog(idx: int, type: String):
	current_slot_processing = idx
	target_type = type
	file_dialog.popup_centered()

func _on_file_selected(path: String):
	slot_data[current_slot_processing][target_type] = path
	# Update preview instantly
	var slot_vbox = container.get_child(current_slot_processing)
	var hbox = slot_vbox.get_child(1) # HBox holds the TextureButtons
	var new_tex = _safe_load_texture(path)
	if new_tex != null:
		if target_type == "normal":
			hbox.get_child(0).texture_normal = new_tex
		else:
			hbox.get_child(1).texture_normal = new_tex

func _cancel():
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	get_viewport().set_input_as_handled()
	# Reset slot tracker data so next open they start clean
	for i in range(10):
		slot_data[i]["normal"] = ""
		slot_data[i]["dizzy"] = ""
		var chk = container.get_child(i).get_child(2)
		chk.button_pressed = false

func _apply_all():
	print("Applying all changes to memory...")
	var changes_made = false
	var sprite_frames = get_parent().moles[0].mole_sprite.sprite_frames
	
	for idx in range(10):
		var data = slot_data[idx]
		if data["normal"] != "" or data["dizzy"] != "":
			changes_made = true
			
			var aligned_norm: Image
			var norm_img: Image
			
			if data["normal"] != "":
				norm_img = Image.load_from_file(data["normal"])
				if norm_img != null:
					norm_img.convert(Image.FORMAT_RGBA8)
					aligned_norm = _align_image(norm_img)
					var norm_tex = ImageTexture.create_from_image(aligned_norm)
					sprite_frames.set_frame("default_" + str(idx), 0, norm_tex)
				
			var aligned_dizzy: Image
			if data["auto"]:
				if norm_img == null:
					var existing_tex = sprite_frames.get_frame_texture("default_" + str(idx), 0)
					if existing_tex != null:
						norm_img = existing_tex.get_image()
				if norm_img != null:
					aligned_dizzy = await _generate_dizzy_native(norm_img)
			else:
				if data["dizzy"] != "":
					var diz_img = Image.load_from_file(data["dizzy"])
					if diz_img != null:
						diz_img.convert(Image.FORMAT_RGBA8)
						aligned_dizzy = _align_image(diz_img)
				elif aligned_norm != null:
					aligned_dizzy = aligned_norm # fallback if they forgot to provide dizzy but provided normal
					
			if aligned_dizzy != null:
				var dizzy_tex = ImageTexture.create_from_image(aligned_dizzy)
				sprite_frames.set_frame("dizzy_" + str(idx), 0, dizzy_tex)
						
	if changes_made:
		print("Restarting game manually to reflect new memory textures.")
		get_tree().paused = false
		get_parent().restart_game()
		_cancel()
	else:
		_cancel()

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and event.is_command_or_control_pressed():
		visible = !visible
		if visible:
			get_tree().paused = true
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			get_tree().paused = false
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		get_viewport().set_input_as_handled()

func _align_image(input_img: Image) -> Image:
	var w = input_img.get_width()
	var h = input_img.get_height()
	
	var scale_w = CANVAS_WIDTH / float(w)
	var scale_h = HOLE_BOTTOM_Y / float(h)
	var scale_factor = min(scale_w, scale_h)
	
	var new_w = maxi(1, int(w * scale_factor))
	var new_h = maxi(1, int(h * scale_factor))
	
	var resized = input_img.duplicate()
	resized.resize(new_w, new_h, Image.INTERPOLATE_LANCZOS)
	
	var final_canvas = Image.create(CANVAS_WIDTH, CANVAS_HEIGHT, false, Image.FORMAT_RGBA8)
	
	var x_pos = int((CANVAS_WIDTH - new_w) / 2.0)
	var y_pos = HOLE_BOTTOM_Y - new_h
	
	final_canvas.blend_rect(resized, Rect2i(0, 0, new_w, new_h), Vector2i(x_pos, y_pos))
	return final_canvas

func _generate_dizzy_native(input_img: Image) -> Image:
	var aligned = _align_image(input_img)
	var rect = aligned.get_used_rect()
	if rect.size.x == 0:
		return aligned
		
	var vp = SubViewport.new()
	vp.size = Vector2i(CANVAS_WIDTH, CANVAS_HEIGHT)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	
	var tex = ImageTexture.create_from_image(aligned)
	
	# base ghost
	var b = Sprite2D.new()
	b.texture = tex
	b.centered = false
	b.modulate = Color(1, 1, 1, 0.75)
	vp.add_child(b)
	
	# left ghost
	var lg = Sprite2D.new()
	lg.texture = tex
	lg.centered = false
	lg.position = Vector2(-12, 0)
	lg.modulate = Color(1, 1, 1, 0.35)
	vp.add_child(lg)
	
	# right ghost
	var rg = Sprite2D.new()
	rg.texture = tex
	rg.centered = false
	rg.position = Vector2(12, 0)
	rg.modulate = Color(1, 1, 1, 0.35)
	vp.add_child(rg)
	
	var center_x = rect.position.x + (rect.size.x / 2)
	var top_y = rect.position.y
	
	# swirl background via Label node using emoji/unicode (optional, we can just use stars)
	# draw stars
	for params in [[-50, 0, 0.8], [0, -30, 1.2], [50, 0, 1.0]]:
		var star = Label.new()
		star.text = "⭐"
		star.add_theme_font_size_override("font_size", max(20, rect.size.x * 0.1 * params[2]))
		star.position = Vector2(center_x + params[0] - 15, top_y - 40 + params[1])
		vp.add_child(star)
		
	# draw X eyes
	var eye_offset = rect.size.x * 0.15
	var eye_y = rect.position.y + rect.size.y * 0.2
	for side in [-1, 1]:
		var eye = Label.new()
		eye.text = "❌"
		eye.add_theme_font_size_override("font_size", max(30, rect.size.x * 0.25))
		eye.add_theme_color_override("font_color", Color(0,0,0,1))
		eye.position = Vector2(center_x + side * eye_offset - 25, eye_y - 25)
		vp.add_child(eye)
		
	# wait for render
	await get_tree().process_frame
	await get_tree().process_frame
	
	var final_img = vp.get_texture().get_image()
	vp.queue_free()
	return final_img
