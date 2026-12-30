extends VBoxContainer
## Обновления: блок в главном меню, проверка выпусков на GitHub, скачивание.
## Скачанный файл подключает boot.gd при следующем запуске.

const SITE := "https://github.com/Lukashev97/racing/releases/latest"
const DIR := "user://updates"
const SETTINGS := "user://settings.cfg"

enum Step { IDLE, CHECKING, FOUND, LOADING, READY, NEED_INSTALL }

var version := str(ProjectSettings.get_setting("application/config/version"))
var _url := SITE + "/download/"
var _step := Step.IDLE
var _found := {}
var _status: Label
var _text := ""
var _args := []
var _button: Button
var _http: HTTPRequest


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--update-url="):
			_url = a.get_slice("=", 1)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	_checkbox(row, "Проверять обновления", "check")
	_checkbox(row, "Ставить автоматически", "auto")
	_button = Button.new()
	_button.custom_minimum_size.y = 40
	_button.add_theme_font_size_override("font_size", 19)
	_button.pressed.connect(_pressed)
	add_child(_button)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 16)
	add_child(_status)
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 20.0
	add_child(_http)
	_show(Step.IDLE, "Версия %s", [version])
	if version == "dev":
		_show(Step.IDLE, "Версия для разработки, обновления выключены")
		_button.disabled = true
		return
	get_tree().create_timer(2.0).timeout.connect(_mark_good)
	if _setting("check"):
		check()


func _checkbox(row: Control, text: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.add_theme_font_size_override("font_size", 17)
	c.button_pressed = _setting(key)
	c.toggled.connect(func(on: bool) -> void:
		var file := ConfigFile.new()
		file.load(SETTINGS)
		file.set_value("updates", key, on)
		file.save(SETTINGS))
	row.add_child(c)


func _setting(key: String) -> bool:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	return bool(file.get_value("updates", key, true))


## Обычный выход тоже значит, что версия рабочая: при падении сюда не попадаем.
func _exit_tree() -> void:
	_mark_good()


## Игра дошла до меню и работает: обновление исправно.
func _mark_good() -> void:
	var state := ConfigFile.new()
	if state.load(DIR + "/state.cfg") == OK and state.get_value("pack", "version", "") == version:
		state.set_value("pack", "tries", 0)
		state.save(DIR + "/state.cfg")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _status:
		_write()


## Надпись помним по частям, чтобы сменить её вместе с языком.
func _show(step: Step, text: String, args := []) -> void:
	_step = step
	_text = text
	_args = args
	_write()
	_button.disabled = step in [Step.CHECKING, Step.LOADING]
	if step == Step.READY and "--update-now" in OS.get_cmdline_user_args():
		_pressed.call_deferred()  # для проверки перезапуска без мыши


func _write() -> void:
	var args := _args.map(func(a: Variant) -> Variant: return _notes() if a is StringName else a)
	_status.text = tr(_text) % args if args else tr(_text)
	_button.text = {
		Step.IDLE: "Проверить обновления", Step.CHECKING: "Проверяем...", Step.LOADING: "Скачиваем...",
		Step.FOUND: tr("Обновить до %s") % _found.get("version", ""), Step.READY: "Перезапустить и обновить",
		Step.NEED_INSTALL: "Открыть страницу загрузки"}[_step]


## Описание выпуска: русский текст, пустая строка, английский.
func _notes() -> String:
	var parts: PackedStringArray = _found.notes.split("\n\n", false)
	return "" if parts.is_empty() else parts[-1] if TranslationServer.get_locale() == "en" else parts[0]


func _pressed() -> void:
	match _step:
		Step.IDLE:
			check(true)
		Step.FOUND:
			_download()
		Step.READY:
			OS.set_restart_on_exit(true, OS.get_cmdline_args())
			get_tree().quit()
		Step.NEED_INSTALL:
			OS.shell_open(SITE)


func check(by_hand := false) -> void:
	_show(Step.CHECKING, "Версия %s", [version])
	_http.download_file = ""
	_http.body_size_limit = 100000
	_http.timeout = 20.0
	if _http.request(_url + "manifest.json") != OK:
		_show(Step.IDLE, "Не удалось проверить обновления. Версия %s", [version])
		return
	var r: Array = await _http.request_completed
	var data: Variant = null
	if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
		data = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	_found = _read_manifest(data)
	if _found.is_empty():
		_show(Step.IDLE, "Не удалось проверить обновления. Версия %s", [version])
		return
	if not _newer(_found.version, version):
		_show(Step.IDLE, "Версия %s, самая новая", [version])
		return
	var v := Engine.get_version_info()
	if _found.engine != "%d.%d.%d" % [v.major, v.minor, v.patch]:
		_show(Step.NEED_INSTALL, "Вышла версия %s. Её нужно скачать целиком", [_found.version])
		return
	var state := ConfigFile.new()
	state.load(DIR + "/state.cfg")
	if state.get_value("pack", "version", "") == _found.version:
		_show(Step.READY, "Версия %s уже скачана", [_found.version])
		return
	_show(Step.FOUND, "Вышла версия %s, %.1f МБ\n%s", [_found.version, _found.size / 1048576.0, &"notes"])
	if _setting("auto") and not by_hand and state.get_value("pack", "bad", "") != _found.version:
		_download()


## Проверяем каждое поле: этот файл приходит из интернета. Пустой словарь: не подошёл.
func _read_manifest(data: Variant) -> Dictionary:
	var name_re := RegEx.create_from_string("^[A-Za-z0-9_-]+\\.pck$")
	var ver_re := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	var sha_re := RegEx.create_from_string("^[0-9a-f]{64}$")
	if not data is Dictionary or not data.get("files") is Dictionary:
		return {}
	var f: Variant = data.files.get(OS.get_name())
	if not f is Dictionary:
		return {}
	var out := {version = str(data.get("version")), engine = str(data.get("engine")), notes = str(data.get("notes", "")).left(600),
		file = str(f.get("name")), sha256 = str(f.get("sha256")), size = int(f.get("size", 0))}
	if not name_re.search(out.file) or not ver_re.search(out.version) or not sha_re.search(out.sha256) or out.size <= 0:
		return {}
	return out


func _download() -> void:
	_show(Step.LOADING, "")
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "/racing-%s.pck" % _found.version
	_http.download_file = path + ".part"
	_http.body_size_limit = _found.size
	_http.timeout = 0.0
	if _http.request(_url + _found.file) != OK:
		_show(Step.FOUND, "Не удалось начать загрузку")
		return
	var r: Array = await _http.request_completed
	_http.download_file = ""
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		_show(Step.FOUND, "Загрузка прервалась, попробуйте ещё раз")
		return
	if FileAccess.get_sha256(path + ".part") != _found.sha256:
		DirAccess.remove_absolute(path + ".part")
		_show(Step.FOUND, "Файл повреждён, обновление отменено")
		return
	DirAccess.rename_absolute(path + ".part", path)
	var state := ConfigFile.new()
	state.set_value("pack", "version", _found.version)
	state.set_value("pack", "file", path.get_file())
	state.set_value("pack", "engine", _found.engine)
	state.set_value("pack", "tries", 0)
	state.save(DIR + "/state.cfg")
	_show(Step.READY, "Версия %s скачана, включится при следующем запуске\n%s", [_found.version, &"notes"])


func _process(_dt: float) -> void:
	if _step == Step.LOADING:
		_status.text = "%d%%" % clampi(100 * _http.get_downloaded_bytes() / int(_found.size), 0, 100)


func _newer(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false
