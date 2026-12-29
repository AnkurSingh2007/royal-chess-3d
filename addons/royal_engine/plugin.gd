@tool
extends EditorPlugin

const ENGINE_PATH = "res://native/android/arm64-v8a/libstockfish.so"
const ENGINE_SHA256 = "45d54ddacae41a91a7a673fd32623d9873eb76fc3117dda29459edb3b3dd844c"

class ExportEngine extends EditorExportPlugin:
	func _export_begin(features:PackedStringArray,_is_debug:bool,_path:String,_flags:int)->void:
		if "android" in features:
			if not FileAccess.file_exists(ENGINE_PATH) or FileAccess.get_sha256(ENGINE_PATH) != ENGINE_SHA256:
				push_error("ROYAL_ENGINE_REJECTED: missing or unreviewed Stockfish. Android artifacts must pass tools/android_release_gate.py.")
				return
			add_shared_object(ENGINE_PATH,PackedStringArray(["arm64-v8a"]),"")
			print("ROYAL: adding SHA-256 verified standalone Stockfish native executable")
	func _get_name()->String:return "RoyalChessOfflineEngine"

var exporter:EditorExportPlugin
func _enter_tree()->void:
	exporter=ExportEngine.new();add_export_plugin(exporter)
func _exit_tree()->void:
	if exporter:remove_export_plugin(exporter);exporter=null
