class_name AccessibleSubtitlePanel
extends PanelContainer

## Runtime subtitle panel with large text, speaker labels, high contrast,
## adjustable background opacity, and a simple timed queue.

signal subtitle_started(speaker: String, text: String)
signal subtitle_finished(speaker: String, text: String)
signal queue_empty

@export var speaker: String = "":
	set(value):
		speaker = value
		_refresh()
@export_multiline var subtitle_text: String = "":
	set(value):
		subtitle_text = value
		_refresh()
@export_range(14, 64, 1) var font_size: int = 28:
	set(value):
		font_size = value
		_refresh()
@export_range(0.0, 1.0, 0.05) var background_opacity: float = 0.78:
	set(value):
		background_opacity = value
		_refresh()
@export var high_contrast: bool = true:
	set(value):
		high_contrast = value
		_refresh()
@export var show_speaker: bool = true:
	set(value):
		show_speaker = value
		_refresh()
@export_range(320, 1600, 10) var max_panel_width: int = 960:
	set(value):
		max_panel_width = value
		_refresh()
@export var hide_when_empty: bool = true

var _speaker_label: Label
var _text_label: Label
var _queue: Array[Dictionary] = []
var _timer: Timer
var _current: Dictionary = {}


func _ready() -> void:
	_build_controls()
	_refresh()
	if hide_when_empty and subtitle_text.strip_edges().is_empty():
		visible = false


func set_subtitle(new_speaker: String, new_text: String, duration_seconds: float = 0.0) -> void:
	_queue.clear()
	_show_line({"speaker": new_speaker, "text": new_text, "duration": duration_seconds})


func queue_subtitle(new_speaker: String, new_text: String, duration_seconds: float = 3.0) -> void:
	_queue.append({"speaker": new_speaker, "text": new_text, "duration": duration_seconds})
	if _current.is_empty():
		_show_next()


func queue_subtitles(lines: Array) -> void:
	for line_value in lines:
		if line_value is Dictionary:
			var line: Dictionary = line_value
			queue_subtitle(
				String(line.get("speaker", "")),
				String(line.get("text", "")),
				float(line.get("duration", 3.0))
			)


func clear_subtitles() -> void:
	_queue.clear()
	_current.clear()
	if is_instance_valid(_timer):
		_timer.stop()
	speaker = ""
	subtitle_text = ""
	if hide_when_empty:
		visible = false


func set_accessibility_options(options: Dictionary) -> void:
	if options.has("font_size"):
		font_size = int(options["font_size"])
	if options.has("background_opacity"):
		background_opacity = float(options["background_opacity"])
	if options.has("high_contrast"):
		high_contrast = bool(options["high_contrast"])
	if options.has("show_speaker"):
		show_speaker = bool(options["show_speaker"])
	if options.has("max_panel_width"):
		max_panel_width = int(options["max_panel_width"])
	_refresh()


func _build_controls() -> void:
	if is_instance_valid(_text_label):
		return
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)

	_speaker_label = Label.new()
	_speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_speaker_label)

	_text_label = Label.new()
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text_label)

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)


func _refresh() -> void:
	if not is_node_ready():
		return
	_build_controls()
	custom_minimum_size.x = float(max_panel_width)
	_speaker_label.text = speaker
	_speaker_label.visible = show_speaker and not speaker.strip_edges().is_empty()
	_text_label.text = subtitle_text

	var background := Color(0.0, 0.0, 0.0, background_opacity)
	var foreground := Color.WHITE
	var speaker_color := Color(1.0, 0.82, 0.25)
	if not high_contrast:
		background = Color(0.08, 0.10, 0.14, background_opacity)
		foreground = Color(0.94, 0.96, 1.0)
		speaker_color = Color(0.55, 0.85, 1.0)

	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.border_color = Color(1.0, 1.0, 1.0, 0.35 if high_contrast else 0.15)
	style.set_border_width_all(2 if high_contrast else 1)
	add_theme_stylebox_override("panel", style)

	_speaker_label.add_theme_font_size_override("font_size", maxi(14, font_size - 6))
	_speaker_label.add_theme_color_override("font_color", speaker_color)
	_text_label.add_theme_font_size_override("font_size", font_size)
	_text_label.add_theme_color_override("font_color", foreground)
	if not subtitle_text.strip_edges().is_empty():
		visible = true


func _show_next() -> void:
	if _queue.is_empty():
		_current.clear()
		if hide_when_empty:
			visible = false
		queue_empty.emit()
		return
	_show_line(_queue.pop_front())


func _show_line(line: Dictionary) -> void:
	_current = line.duplicate()
	speaker = String(line.get("speaker", ""))
	subtitle_text = String(line.get("text", ""))
	visible = true
	subtitle_started.emit(speaker, subtitle_text)
	var duration := float(line.get("duration", 0.0))
	if duration > 0.0:
		_timer.start(duration)
	elif is_instance_valid(_timer):
		_timer.stop()


func _on_timer_timeout() -> void:
	if not _current.is_empty():
		subtitle_finished.emit(
			String(_current.get("speaker", "")),
			String(_current.get("text", ""))
		)
	_current.clear()
	_show_next()
