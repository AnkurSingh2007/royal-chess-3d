@tool
extends EditorPlugin

class ExportEngine extends EditorExportPlugin:
	func _export_begin(features:PackedStringArray,_is_debug:bool,_path:String,_flags:int)->void:
		if "android" in features:
			var binary:="res://native/android/arm64-v8a/libstockfish.so"
			if FileAccess.file_exists(binary):
				add_shared_object(binary,PackedStringArray(["arm64-v8a"]),"")
				print("ROYAL: adding verified standalone Stockfish native executable")
	func _get_name()->String:return "RoyalChessOfflineEngine"

var exporter:EditorExportPlugin
func _enter_tree()->void:
	exporter=ExportEngine.new();add_export_plugin(exporter)
func _exit_tree()->void:
	if exporter:remove_export_plugin(exporter);exporter=null
