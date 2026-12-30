class_name Specs
## Характер машин. Числа множители к общим настройкам в car.gd: 1.0 как у McLaren W1.
## top скорость, accel разгон, boost тяга нитро, brake тормоза, grip поворот без заноса,
## drift поворот в заносе, stick как цепко едет за носом, turn отзывчивость на малой скорости,
## angle угол заноса, charge сколько нитро даёт занос, mass масса (тяжёлую труднее сбить).
## loud выравнивает громкость мотора, дБ; turbo: слышен сброс давления. Сами моторы в tools/make_sounds.py.

const CARS := {
	"w1": {loud = 0.0, turbo = true, author = "Ricy", title = "McLaren W1", note = "Ровная во всём, прощает ошибки", color = Color(0.95, 0.4, 0.05),
		top = 1.0, accel = 1.0, boost = 1.0, brake = 1.0, grip = 1.0, drift = 1.0, stick = 1.0, turn = 1.0, angle = 1.0, charge = 1.0, mass = 1.0},
	"one1": {loud = 2.0, turbo = true, author = "jkazulyblanco", title = "Koenigsegg One:1", note = "Самая быстрая на прямой, но неохотно поворачивает", color = Color(0.75, 0.03, 0.05),
		top = 1.05, accel = 0.84, boost = 0.9, brake = 0.95, grip = 0.88, drift = 0.86, stick = 0.9, turn = 0.92, angle = 0.95, charge = 1.0, mass = 1.1},
	"p1": {loud = -1.0, turbo = true, author = "ALIEEEN", title = "McLaren P1 GTR", note = "Гоночная: цепко держит дорогу, поздно тормозит", color = Color(0.95, 0.85, 0.1),
		top = 0.985, accel = 1.08, boost = 1.0, brake = 1.25, grip = 1.2, drift = 1.1, stick = 1.4, turn = 1.12, angle = 0.8, charge = 0.8, mass = 0.92},
	"p72": {loud = 3.5, turbo = false, author = "ROH3D", title = "De Tomaso P72", note = "Королева заноса: скользит глубоко и быстро копит нитро", color = Color(0.5, 0.12, 0.65),
		top = 0.98, accel = 0.96, boost = 1.0, brake = 0.9, grip = 0.88, drift = 1.08, stick = 0.7, turn = 1.05, angle = 1.35, charge = 1.7, mass = 0.96},
	"revuelto": {loud = -2.0, turbo = false, author = "ALIEEEN", title = "Lamborghini Revuelto", note = "Полный привод: рвёт с места и выстреливает на нитро", color = Color(0.1, 0.65, 0.15),
		top = 0.985, accel = 1.2, boost = 1.2, brake = 1.05, grip = 1.0, drift = 0.94, stick = 1.1, turn = 0.97, angle = 0.85, charge = 0.9, mass = 1.12},
}
const ORDER: Array[String] = ["one1", "p1", "w1", "revuelto", "p72"]
