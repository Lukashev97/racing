extends RefCounted
## Глава 1. Каньон: трасса, свет, окрестности, заезды и перевод.
## Без class_name: класс, пришедший с обновлением, старая сборка по имени не найдёт.

const ID := "canyon"  # под этим именем хранятся звёзды, менять нельзя
const TITLE := "Каньон"
const PRIZE := "sls"  # машина босса и награда за победу над ним
const GRIP := 1.0  # сцепление с дорогой вне заноса
const NIGHT := false  # фары у машин
const ROAD := "res://shaders/road.gdshader"
const WALL := "res://shaders/wall.gdshader"
const POINTS: Array[Vector3] = [
	Vector3(0, 0, 150), Vector3(0, 0, -100), Vector3(0, 2, -330), Vector3(90, 8, -500),
	Vector3(280, 14, -540), Vector3(420, 16, -430), Vector3(430, 12, -260), Vector3(540, 8, -130),
	Vector3(720, 10, -130), Vector3(830, 14, 10), Vector3(780, 10, 190), Vector3(600, 4, 240),
	Vector3(480, 2, 330), Vector3(330, 0, 420), Vector3(120, 0, 410), Vector3(20, 0, 300)]
# Трамплины: [номер сечения, место поперёк]. Дальше 120-150 м без крутых поворотов, чтобы было куда сесть.
const RAMPS := [[27, 5.5], [70, -5.5], [128, 5.5], [512, 5.5], [560, -5.5], [632, 5.5]]
# По одному бусту, чтобы за него приходилось бороться: [доля круга, место поперёк дороги, что лежит].
# Доля сдвигается до ближайшей прямой. Щитов мало, иначе пропадают тараны.
const SPOTS := [[0.09, 0.0, Pickups.NITRO], [0.2, -5.0, Pickups.NITRO], [0.31, 4.0, Pickups.ARMOR], [0.42, 0.0, Pickups.NITRO],
	[0.53, 5.0, Pickups.NITRO], [0.64, -4.0, Pickups.NITRO], [0.75, 0.0, Pickups.ARMOR], [0.87, -3.0, Pickups.NITRO]]

# mode: race гонка, out на вылет, hunt охота. rivals: номера из BOTS. power: прибавка к их силе.
# Цель: [что считаем, сколько, надпись]. Каждая цель это звезда, собирать их можно за несколько попыток.
const EVENTS := [
	{title = "Разминка", mode = "race", laps = 2, rivals = [0, 1, 2, 3], power = -0.03,
		about = "Гонка на два круга против всех четверых",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 1000, "Проехать 1000 м в заносе"]]},
	{title = "В полёте", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = -0.015,
		about = "Гонка на три круга. Трамплины дают ускорение",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["ramps", 8, "Прыгнуть с восьми трамплинов"]]},
	{title = "На вылет", mode = "out", rivals = [0, 1, 2, 3], power = -0.01,
		about = "Первый вылет через 40 секунд, дальше каждые 20 выбывает последний",
		goals = [["place", 3, "Остаться в тройке"], ["place", 1, "Остаться последним на трассе"], ["knocks", 1, "Сбить соперника"]]},
	{title = "Охота", mode = "hunt", time = 90.0, rivals = [0, 1, 2, 3], power = -0.01, anger = 2.5,
		about = "90 секунд: побеждает тот, кто собьёт больше всех",
		goals = [["knocks", 2, "Сбить двоих"], ["place", 1, "Сбить больше всех"], ["knocks", 4, "Сбить четверых"]]},
	{title = "Без ошибок", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.01, anger = 1.3,
		about = "Гонка на три круга. Соперники быстрее и злее",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["clean", 0, "Ни разу не разбиться"]]},
	{title = "Дуэль со Штормом", mode = "race", laps = 3, rivals = [3], power = -0.02, anger = 1.5, boss = true,
		about = "Один на один, три круга. Победите, и его Mercedes SLS AMG ваш",
		goals = [["place", 1, "Победить Шторма"], ["knocks", 1, "Сбить Шторма"], ["clean", 0, "Ни разу не разбиться"]]},
]

const EN := {
	"Каньон": "Canyon",
	"Разминка": "Warm-up",
	"Гонка на два круга против всех четверых": "A two-lap race against all four rivals",
	"В полёте": "Airborne",
	"Гонка на три круга. Трамплины дают ускорение": "A three-lap race. Ramps give a speed boost",
	"На вылет": "Elimination",
	"Первый вылет через 40 секунд, дальше каждые 20 выбывает последний": "First elimination after 40 seconds, then the last car is out every 20",
	"Охота": "Hunt",
	"90 секунд: побеждает тот, кто собьёт больше всех": "90 seconds: whoever knocks out the most rivals wins",
	"Без ошибок": "No mistakes",
	"Гонка на три круга. Соперники быстрее и злее": "A three-lap race. Rivals are faster and meaner",
	"Дуэль со Штормом": "Duel with Storm",
	"Один на один, три круга. Победите, и его Mercedes SLS AMG ваш": "One on one, three laps. Win and his Mercedes SLS AMG is yours",
	"Приехать в тройке": "Finish in the top three",
	"Победить": "Win",
	"Проехать 1000 м в заносе": "Drift for 1000 m",
	"Прыгнуть с восьми трамплинов": "Jump off eight ramps",
	"Остаться в тройке": "Stay in the top three",
	"Остаться последним на трассе": "Be the last car standing",
	"Сбить соперника": "Knock out a rival",
	"Сбить двоих": "Knock out two",
	"Сбить больше всех": "Knock out the most",
	"Сбить четверых": "Knock out four",
	"Ни разу не разбиться": "Never get wrecked",
	"Победить Шторма": "Beat Storm",
	"Сбить Шторма": "Knock out Storm",
}


## Солнце, небо и туман. Общие настройки картинки задаёт main.gd.
static func light(sun: DirectionalLight3D, env: Environment) -> void:
	sun.rotation_degrees = Vector3(-34, 52, 0)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.83, 0.62)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("clouds", Canyon.noise_tex(0.008))
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_energy = 0.9
	env.glow_intensity = 0.6
	env.fog_light_color = Color(0.86, 0.62, 0.45)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0011
	env.adjustment_saturation = 1.12


## Всё вокруг дороги. Полотно, бортики, трамплины и ворота трасса строит сама.
static func build(track: Track) -> void:
	track.posts(Color(1.0, 0.75, 0.3), Color(1.0, 0.5, 0.1))
	var canyon := Canyon.new(track)
	track.add_child(canyon)
	canyon.build()
