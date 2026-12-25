@tool
extends EditorPlugin
## Puts the sign-in library into Android builds. Its source is in java/, and
## tools/build_android_plugin.sh turns it into tickerton_google.aar.

var _out: Export


func _enter_tree() -> void:
	_out = Export.new()
	add_export_plugin(_out)


func _exit_tree() -> void:
	remove_export_plugin(_out)


class Export extends EditorExportPlugin:
	func _get_name() -> String:
		return "TickertonGoogle"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["tickerton_google/tickerton_google.aar"]

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return ["com.google.android.gms:play-services-auth:22.0.0"]
