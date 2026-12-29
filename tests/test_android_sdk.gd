extends SceneTree
const SF=preload("res://scripts/stockfish.gd")
func _initialize():
	for sdk in [-1,0,25]:
		assert(not SF.supported_android_sdk(sdk))
	for sdk in [26,28,30,35,36]:
		assert(SF.supported_android_sdk(sdk))
	for value in ["", "?", "14.0", "-1", "0", "1000", "35\n2"]:
		assert(SF.parse_android_sdk(value)==-1)
	assert(SF.parse_android_sdk(" 35\n")==35)
	assert(SF._native_neighbor("/data/app/example/lib/arm64/libgodot_android.so").ends_with("/lib/arm64/libstockfish.so"))
	assert(SF._native_neighbor("/data/app/example/lib/arm64-v8a/libgodot_android.so").ends_with("/lib/arm64-v8a/libstockfish.so"))
	assert(SF._native_neighbor("/data/app/example/base.apk!/lib/arm64-v8a/libgodot_android.so")=="")
	assert(SF._native_neighbor("/tmp/libgodot_android.so")=="")
	assert(SF._launch_error("exec: Permission denied /private/path")=="Engine execution denied")
	assert(SF._launch_error("CANNOT LINK EXECUTABLE /private/path")=="Native engine linker failed")
	assert(SF._launch_error("secret diagnostic")=="Engine process exited")
	if OS.get_name()!="Android":
		assert(SF.android_sdk_int()==-1)
	print("ROYAL_ANDROID_SDK_PASS API 26 minimum; non-Android JNI absence safe")
	quit()
