@tool
extends EditorPlugin

const DockScript := preload("res://addons/export_doctor/export_doctor_dock.gd")
const SubtitlePanelScript := preload("res://addons/export_doctor/accessible_subtitle_panel.gd")

var _dock: Control


func _enter_tree() -> void:
	_dock = DockScript.new()
	_dock.name = "ExportDoctor"
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	var plugin_icon: Texture2D = null
	if ResourceLoader.exists("res://addons/export_doctor/icon.png"):
		plugin_icon = load("res://addons/export_doctor/icon.png") as Texture2D
	add_custom_type(
		"AccessibleSubtitlePanel",
		"PanelContainer",
		SubtitlePanelScript,
		plugin_icon
	)


func _exit_tree() -> void:
	remove_custom_type("AccessibleSubtitlePanel")
	if is_instance_valid(_dock):
		remove_control_from_docks(_dock)
		_dock.queue_free()
	_dock = null
