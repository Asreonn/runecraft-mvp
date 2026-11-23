@tool
extends EditorPlugin
## Register raw-asset packing for both editor and command-line exports.

const RawExport := preload("res://addons/runtime_assets/raw_export.gd")
var _exporter: EditorExportPlugin

func _enter_tree() -> void:
	_exporter = RawExport.new()
	add_export_plugin(_exporter)

func _exit_tree() -> void:
	remove_export_plugin(_exporter)
	_exporter = null
