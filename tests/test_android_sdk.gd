extends SceneTree
const SF=preload("res://scripts/stockfish.gd")
func _initialize():
	for sdk in [-1,0,25]:
		assert(not SF.supported_android_sdk(sdk))
	for sdk in [26,28,30,35,36]:
		assert(SF.supported_android_sdk(sdk))
	if OS.get_name()!="Android":
		assert(SF.android_sdk_int()==-1)
	print("ROYAL_ANDROID_SDK_PASS API 26 minimum; non-Android JNI absence safe")
	quit()
