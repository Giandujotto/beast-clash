class_name ParticleLayer
extends Node2D
## Particelle quadrate a pixel interi per colpi, polvere ed eliminazioni.


class Particle:
	var at: Vector2
	var velocity: Vector2
	var color: Color
	var size: float
	var life: int
	var age := 0
	var gravity: float


const LIMIT := 400

var _particles: Array[Particle] = []


func burst(at: Vector2, count: int, speed: float, color: Color, gravity := 0.0,
		direction := Vector2.ZERO, spread := PI) -> void:
	for i in count:
		if _particles.size() >= LIMIT:
			return
		var particle := Particle.new()
		particle.at = at
		particle.velocity = Vector2.from_angle(direction.angle() + randf_range(-spread, spread)) \
			* speed * randf_range(0.3, 1.0)
		particle.color = color.lerp(Color.WHITE, randf_range(0.0, 0.6))
		particle.size = randf_range(1.5, 4.5)
		particle.life = randi_range(12, 26)
		particle.gravity = gravity
		_particles.append(particle)


## Colonna di energia dal bordo verso il centro dello schermo.
func blast(at: Vector2, inward: Vector2, color: Color) -> void:
	for i in 5:
		burst(at, 26, 120.0 + i * 110.0, color if i % 2 == 0 else Color.WHITE, 0.0, inward, 0.12 + i * 0.05)


func tick() -> void:
	for particle in _particles:
		particle.age += 1
		particle.velocity.y += particle.gravity / 60.0
		particle.velocity *= 0.95
		particle.at += particle.velocity / 60.0
	_particles = _particles.filter(func(p: Particle) -> bool: return p.age < p.life)
	queue_redraw()


func _draw() -> void:
	for particle in _particles:
		var size := maxf(roundf(particle.size * (1.0 - float(particle.age) / particle.life)), 1.0)
		draw_rect(Rect2(particle.at.round(), Vector2.ONE * size), particle.color)
