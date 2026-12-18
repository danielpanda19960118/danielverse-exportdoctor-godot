extends Control

const SubtitlePanelScene := preload("res://addons/export_doctor/accessible_subtitle_panel.tscn")

var _subtitle_panel: AccessibleSubtitlePanel
var _status_label: Label
var _large_text := false
var _high_contrast := true


func _ready() -> void:
	_build_demo()
	_play_sample_subtitles()


func _build_demo() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.09, 0.14)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 48.0
	column.offset_top = 40.0
	column.offset_right = -48.0
	column.offset_bottom = -210.0
	column.add_theme_constant_override("separation", 16)
	add_child(column)

	var title := Label.new()
	title.text = "DanielVerse ExportDoctor Demo"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(title)

	var body := Label.new()
	body.text = "Enable the ExportDoctor plugin, open the ExportDoctor dock, and run an audit. The sample CSV files intentionally contain a missing translation, a placeholder mismatch, and subtitle timing issues so the report has useful findings."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 22)
	body.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	column.add_child(body)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)

	var replay := Button.new()
	replay.text = "Replay subtitles"
	replay.pressed.connect(_play_sample_subtitles)
	buttons.add_child(replay)

	var text_button := Button.new()
	text_button.text = "Toggle large text"
	text_button.pressed.connect(_toggle_large_text)
	buttons.add_child(text_button)

	var contrast_button := Button.new()
	contrast_button.text = "Toggle high contrast"
	contrast_button.pressed.connect(_toggle_high_contrast)
	buttons.add_child(contrast_button)

	_status_label = Label.new()
	_status_label.text = "Subtitle queue is playing."
	_status_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.94))
	column.add_child(_status_label)

	_subtitle_panel = SubtitlePanelScene.instantiate() as AccessibleSubtitlePanel
	add_child(_subtitle_panel)
	_subtitle_panel.queue_empty.connect(func() -> void:
		_status_label.text = "Subtitle queue finished. Replay it or change the accessibility options."
	)


func _play_sample_subtitles() -> void:
	if not is_instance_valid(_subtitle_panel):
		return
	_subtitle_panel.clear_subtitles()
	_subtitle_panel.queue_subtitles([
		{"speaker": "Narrator", "text": "Before you export, check the details players notice first.", "duration": 3.2},
		{"speaker": "Mira", "text": "Missing translations and fast subtitles are easy to miss.", "duration": 3.2},
		{"speaker": "Narrator", "text": "ExportDoctor turns those checks into one scored report.", "duration": 3.2},
	])
	_status_label.text = "Subtitle queue is playing."


func _toggle_large_text() -> void:
	_large_text = not _large_text
	_subtitle_panel.font_size = 38 if _large_text else 28
	_status_label.text = "Subtitle font size: %d." % _subtitle_panel.font_size


func _toggle_high_contrast() -> void:
	_high_contrast = not _high_contrast
	_subtitle_panel.high_contrast = _high_contrast
	_status_label.text = "High contrast: %s." % ("on" if _high_contrast else "off")
