extends Node
## Запускается первым: подключает скачанное обновление и открывает игру.
## Сам этот файл обновлением не заменить, поэтому он маленький и ни от чего не зависит.

const DIR := "user://updates"


func _ready() -> void:
	_use_update()
	print("Racing ", ProjectSettings.get_setting("application/config/version"))
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


func _use_update() -> void:
	var state := ConfigFile.new()
	if state.load(DIR + "/state.cfg") != OK:
		return
	var built := str(ProjectSettings.get_setting("application/config/version"))
	var version := str(state.get_value("pack", "version", ""))
	var path := DIR + "/" + str(state.get_value("pack", "file", "")).get_file()
	var v := Engine.get_version_info()
	var tries := int(state.get_value("pack", "tries", 0))
	if version.is_empty() or built == "dev":
		return
	# Две попытки подряд не дошли до меню: обновление сломано, возвращаемся к своей версии.
	if tries >= 2:
		state.set_value("pack", "bad", version)
	if tries >= 2 or not _newer(version, built) or state.get_value("pack", "engine", "") != "%d.%d.%d" % [v.major, v.minor, v.patch] or not FileAccess.file_exists(path):
		state.set_value("pack", "version", "")
		state.save(DIR + "/state.cfg")
		_clean("")
		return
	state.set_value("pack", "tries", tries + 1)
	state.save(DIR + "/state.cfg")
	_clean(path.get_file())
	if ProjectSettings.load_resource_pack(path):
		ProjectSettings.set_setting("application/config/version", version)


func _clean(keep: String) -> void:
	for f in DirAccess.get_files_at(DIR):
		if f != keep and f != "state.cfg":
			DirAccess.remove_absolute(DIR + "/" + f)


func _newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false
