extends RefCounted
## Язык игры. Русский текст в коде служит ключом, здесь его английский перевод.
## Без class_name: класс, пришедший с обновлением, старая сборка по имени не найдёт.

const Campaign := preload("res://scripts/campaign.gd")

const EN := {
	# Меню
	"Ехать одному": "Race solo",
	"Создать игру для друга": "Host a game for a friend",
	"IP-адрес друга": "Friend's IP address",
	"Подключиться": "Join",
	"Громкость": "Volume",
	"Выйти из игры": "Quit",
	"Графика: быстро": "Graphics: fast",
	"Графика: красиво": "Graphics: beautiful",
	"Экран: полный": "Display: full screen",
	"Экран: окно": "Display: window",
	"Влево и вправо: выбрать машину\nWASD или стрелки: езда\nПробел в повороте: занос    Shift: нитро\nR: вернуться на трассу    Enter: рестарт    Esc: меню    F: экран    M: звук\n\nГеймпад: RT газ, LT тормоз, X занос, A нитро, Y возврат\nСиний баллон: нитро    Зелёный щит: броня    Трамплин: ускорение":
		"Left and right: choose a car\nWASD or arrows: drive\nSpace in a corner: drift    Shift: nitro\nR: back to track    Enter: restart    Esc: menu    F: display    M: sound\n\nGamepad: RT gas, LT brake, X drift, A nitro, Y reset\nBlue canister: nitro    Green shield: armour    Ramp: speed boost",
	# Кампания
	"Кампания": "Campaign",
	"КАМПАНИЯ": "CAMPAIGN",
	"Назад": "Back",
	"Глава %d. %s": "Chapter %d. %s",
	"Звёзд: %d из %d": "Stars: %d of %d",
	"Глава откроется победой над боссом прошлой": "Beat the previous boss to open this chapter",
	"Откроется за %d звёзд в заездах 1-5, сейчас %d": "Opens at %d stars from events 1-5, you have %d",
	"Сначала получите звезду в прошлом заезде": "Earn a star in the previous event first",
	"Открыто: %s": "Unlocked: %s",
	"ВЫБЫЛ: %s": "OUT: %s",
	"ВЫ ВЫБЫЛИ": "YOU ARE OUT",
	"Вы последний! До вылета %d с": "You are last! Out in %d s",
	"ВЫЛЕТ ЧЕРЕЗ": "NEXT OUT IN",
	"ОХОТА": "HUNT",
	"Сбито: %d": "Knockouts: %d",
	"Esc: к заездам": "Esc: to events",
	"Продержался": "Lasted",
	"Сбито": "Knockouts",
	# Машины
	"Скорость": "Top speed",
	"Разгон": "Acceleration",
	"Управление": "Handling",
	"Занос": "Drift",
	"Тормоза": "Brakes",
	"Масса": "Weight",
	"Модель: %s, Sketchfab, CC BY 4.0, изменена": "Model: %s, Sketchfab, CC BY 4.0, modified",
	"Ровная во всём, прощает ошибки": "Good at everything, forgives mistakes",
	"Самая быстрая на прямой, но неохотно поворачивает": "Fastest on the straights, but reluctant to turn",
	"Гоночная: цепко держит дорогу, поздно тормозит": "A true racer: grips the road and brakes late",
	"Королева заноса: скользит глубоко и быстро копит нитро": "Queen of drift: slides deep and charges nitro fast",
	"Полный привод: рвёт с места и выстреливает на нитро": "All-wheel drive: launches hard and flies on nitro",
	"Лёгкая и послушная, с ней удобно начинать": "Light and obedient, a good car to start with",
	"Точная: едет ровно туда, куда повернули": "Precise: goes exactly where you point it",
	"Мотор сзади: охотно уходит в глубокий занос": "Rear engine: happy to slide into a deep drift",
	"Полный привод: уверенно разгоняется из поворота": "All-wheel drive: strong out of the corners",
	"Быстрая на прямой, в поворотах тяжеловата": "Fast on the straights, a bit heavy in the corners",
	"Цепкая, лучше всех уходит со старта": "Grippy, with a great launch",
	"Тяжёлая, любит скользить, её трудно сбить": "Heavy, loves to slide, hard to knock out",
	"Спокойная и предсказуемая": "Calm and predictable",
	"Лёгкая, резко слушается руля": "Light, with very sharp steering",
	"Самое сильное нитро, но широкая": "The strongest nitro, but a wide body",
	"Легче всех: мгновенно поворачивает, но её просто сбить": "The lightest: turns instantly, but easy to knock out",
	"Ровная в езде и щедрая на нитро в заносе": "Steady to drive, generous with nitro in a drift",
	"Ловкая для гиперкара, копит нитро в заносе": "Agile for a hypercar, charges nitro in a drift",
	"Четыре места и огромная тяга с места": "Four seats and a huge launch",
	"Тяжелее всех: на прямой её не сдвинуть": "The heaviest: immovable on a straight",
	"Закрыта. Откроется вместе с главой «%s»": "Locked. Opens with the chapter “%s”",
	"Закрыта. Победите босса главы «%s»": "Locked. Beat the boss of “%s”",
	"Закрыта. Нужно звёзд в заездах 1-5 главы «%s»: %d, сейчас %d": "Locked. Stars needed in events 1-5 of “%s”: %d, you have %d",
	# Лобби и сеть
	"ЛОББИ": "LOBBY",
	"Готов": "Ready",
	"Не готов": "Not ready",
	"ГОТОВ": "READY",
	"не готов": "not ready",
	"Выйти из лобби": "Leave lobby",
	"Влево и вправо: выбрать машину": "Left and right: choose a car",
	"Вы": "You",
	"Друг": "Friend",
	"ещё не подключился": "not connected yet",
	"Ваш адрес для друга:": "Your address for the friend:",
	"VPN, не Tailscale": "VPN, not Tailscale",
	"Задержка %d мс. Старт, когда готовы оба": "Ping %d ms. The race starts when both are ready",
	"Задержка %d мс": "Ping %d ms",
	"Друг подключился. Enter: в лобби": "Friend connected. Enter: to lobby",
	"Друг отключился": "Friend disconnected",
	"Друг вышел из игры": "Friend left the game",
	"Не удалось подключиться": "Could not connect",
	"Порт %d занят: игра уже запущена?": "Port %d is busy: is the game already running?",
	"Введите IP-адрес друга": "Enter your friend's IP address",
	"Не получилось открыть этот адрес": "Could not open this address",
	"Подключаемся к %s...": "Connecting to %s...",
	"Версии игры разные: у друга %s, у вас %s. Обновитесь": "Game versions differ: friend has %s, you have %s. Please update",
	# Гонка
	"Комета": "Comet",
	"Вихрь": "Whirlwind",
	"Гром": "Thunder",
	"Шторм": "Storm",
	"%d/%d МЕСТО": "POS %d/%d",
	"%d/%d КРУГ\n%s": "LAP %d/%d\n%s",
	"%+d м": "%+d m",
	"км/ч": "km/h",
	"передача": "gear",
	"УСКОРЕНИЕ!": "BOOST!",
	"БРОНЯ %d с": "ARMOUR %d s",
	"НИТРО +%d%%": "NITRO +%d%%",
	"ЗАНОС\n%d м": "DRIFT\n%d m",
	"СТАРТ!": "GO!",
	"АВАРИЯ!": "CRASH!",
	"НОКДАУН! %s": "KNOCKDOWN! %s",
	"Вас сбил %s": "Knocked out by %s",
	"Вы едете в обратную сторону": "You are going the wrong way",
	# Финиш
	"ФИНИШ": "FINISH",
	"ПОБЕДА!": "VICTORY!",
	"%d МЕСТО": "PLACE %d",
	"Время %s": "Time %s",
	"Enter: ещё раз": "Enter: race again",
	"Enter: в лобби": "Enter: to lobby",
	"Друг ещё едет": "Friend is still racing",
	"Место": "Place",
	"Машина": "Car",
	"Время": "Time",
	"Отставание": "Gap",
	"едет": "racing",
	"+%.2f с": "+%.2f s",
	# Обновления
	"Проверять обновления": "Check for updates",
	"Ставить автоматически": "Install automatically",
	"Версия %s": "Version %s",
	"Версия для разработки, обновления выключены": "Development version, updates are off",
	"Проверить обновления": "Check for updates now",
	"Проверяем...": "Checking...",
	"Скачиваем...": "Downloading...",
	"Обновить до %s": "Update to %s",
	"Перезапустить и обновить": "Restart and update",
	"Открыть страницу загрузки": "Open the download page",
	"Не удалось проверить обновления. Версия %s": "Could not check for updates. Version %s",
	"Версия %s, самая новая": "Version %s, up to date",
	"Вышла версия %s. Её нужно скачать целиком": "Version %s is out. It needs a full download",
	"Версия %s уже скачана": "Version %s is already downloaded",
	"Вышла версия %s, %.1f МБ\n%s": "Version %s is out, %.1f MB\n%s",
	"Не удалось начать загрузку": "Could not start the download",
	"Загрузка прервалась, попробуйте ещё раз": "The download was interrupted, please try again",
	"Файл повреждён, обновление отменено": "The file is damaged, update cancelled",
	"Версия %s скачана, включится при следующем запуске\n%s": "Version %s is downloaded and will start next time\n%s",
}

const FLAGS := {
	"ru": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 45 30"><rect width="45" height="10" fill="#fff"/><rect y="10" width="45" height="10" fill="#0039a6"/><rect y="20" width="45" height="10" fill="#d52b1e"/></svg>""",
	"en": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="7.5 0 45 30"><clipPath id="t"><path d="M30,15h30v15zv15h-30zh-30v-15zv-15h30z"/></clipPath><rect width="60" height="30" fill="#012169"/><path d="M0,0L60,30M60,0L0,30" stroke="#fff" stroke-width="6"/><path d="M0,0L60,30M60,0L0,30" clip-path="url(#t)" stroke="#c8102e" stroke-width="4"/><path d="M30,0v30M0,15h60" stroke="#fff" stroke-width="10"/><path d="M30,0v30M0,15h60" stroke="#c8102e" stroke-width="6"/></svg>""",
}

static var _en: Translation


static func use(locale: String) -> void:
	if _en == null:
		_en = Translation.new()
		_en.locale = "en"
		for words: Dictionary in [EN] + Campaign.CHAPTERS.map(func(c: GDScript) -> Dictionary: return c.EN):
			for key: String in words:
				_en.add_message(key, words[key])
	# Для русского перевод убираем совсем: иначе Godot берёт английский как запасной.
	TranslationServer.remove_translation(_en)
	if locale == "en":
		TranslationServer.add_translation(_en)
	TranslationServer.set_locale(locale)


static func flag(locale: String) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string(FLAGS[locale], 4.0)
	return ImageTexture.create_from_image(img)
