extends Node
class_name ParticleSystem

# Simple CPU particle system drawn via draw calls

class Particle:
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var color: Color
	var color2: Color
	var size: float
	var type: String   # "star","fire","number","pixel"
	var text: String   # for number particles
	var gravity: float

var particles: Array = []
var canvas: Node2D = null  # must be set by owner

func _init(owner_node: Node2D):
	canvas = owner_node

func update(delta: float):
	var alive = []
	for p in particles:
		p.life -= delta
		p.pos  += p.vel * delta
		p.vel.y += p.gravity * delta
		if p.life > 0:
			alive.append(p)
	particles = alive

func draw_all():
	for p in particles:
		var t = p.life / p.max_life
		var alpha = t
		match p.type:
			"star":
				var col = p.color.lerp(p.color2, 1.0 - t)
				col.a   = alpha
				canvas.draw_rect(Rect2(p.pos, Vector2(p.size, p.size)), col)
			"pixel":
				var col = p.color
				col.a   = alpha
				canvas.draw_rect(Rect2(p.pos - Vector2(p.size/2,p.size/2), Vector2(p.size, p.size)), col)
			"number":
				var col = p.color
				col.a   = alpha
				var font = ThemeDB.fallback_font
				var sw   = font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				canvas.draw_string(font, p.pos - Vector2(sw/2, 0), p.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
			"line":
				var col = p.color; col.a = alpha
				canvas.draw_line(p.pos, p.pos + p.vel.normalized() * p.size * 4, col, 2.0)

func emit_damage(pos: Vector2, amount: int):
	_add_number(pos, "-%d" % amount, Color(1.0, 0.3, 0.3), Vector2(randf_range(-20,20), -80))

func emit_heal(pos: Vector2, amount: int):
	_add_number(pos, "+%d HP" % amount, Color(0.4, 1.0, 0.5), Vector2(randf_range(-15,15), -70))

func emit_gold(pos: Vector2, amount: int):
	_add_number(pos, "+%d G" % amount, Color(1.0, 0.88, 0.2), Vector2(randf_range(-20,20), -65))

func emit_stars(pos: Vector2, count: int = 12):
	for _i in range(count):
		var p = Particle.new()
		p.pos      = pos + Vector2(randf_range(-8,8), randf_range(-8,8))
		var speed  = randf_range(40, 120)
		var angle  = randf_range(0, TAU)
		p.vel      = Vector2(cos(angle), sin(angle)) * speed
		p.life     = randf_range(0.4, 0.9)
		p.max_life = p.life
		p.color    = Color(1.0, 0.9, 0.3)
		p.color2   = Color(1.0, 0.5, 0.1)
		p.size     = randf_range(3, 7)
		p.type     = "star"
		p.gravity  = 60.0
		particles.append(p)

func emit_fire(pos: Vector2, count: int = 8):
	for _i in range(count):
		var p = Particle.new()
		p.pos      = pos + Vector2(randf_range(-12,12), randf_range(-4,4))
		p.vel      = Vector2(randf_range(-30,30), randf_range(-80,-30))
		p.life     = randf_range(0.3, 0.7)
		p.max_life = p.life
		p.color    = Color(1.0, randf_range(0.3,0.7), 0.1)
		p.color2   = Color(1.0, 0.9, 0.2)
		p.size     = randf_range(4, 9)
		p.type     = "pixel"
		p.gravity  = -20.0
		particles.append(p)

func emit_explosion(pos: Vector2, count: int = 20, col: Color = Color(1,0.5,0.1)):
	for _i in range(count):
		var p = Particle.new()
		p.pos      = pos
		var speed  = randf_range(60, 200)
		var angle  = randf_range(0, TAU)
		p.vel      = Vector2(cos(angle), sin(angle)) * speed
		p.life     = randf_range(0.2, 0.6)
		p.max_life = p.life
		p.color    = col
		p.color2   = col.lightened(0.5)
		p.size     = randf_range(4, 10)
		p.type     = "pixel"
		p.gravity  = 80.0
		particles.append(p)

func emit_pixels(pos: Vector2, count: int, col: Color, spread: float = 60):
	for _i in range(count):
		var p = Particle.new()
		p.pos      = pos + Vector2(randf_range(-spread/2,spread/2), randf_range(-spread/2,spread/2))
		p.vel      = Vector2(randf_range(-spread,spread), randf_range(-spread,spread))
		p.life     = randf_range(0.3, 0.8)
		p.max_life = p.life
		p.color    = col
		p.color2   = col
		p.size     = randf_range(3, 6)
		p.type     = "pixel"
		p.gravity  = 100.0
		particles.append(p)

func _add_number(pos: Vector2, text: String, col: Color, vel: Vector2):
	var p = Particle.new()
	p.pos      = pos
	p.vel      = vel
	p.life     = 1.2
	p.max_life = p.life
	p.color    = col
	p.color2   = col
	p.size     = 18
	p.type     = "number"
	p.text     = text
	p.gravity  = 0.0
	particles.append(p)
