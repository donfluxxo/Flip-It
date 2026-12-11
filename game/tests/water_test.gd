extends SceneTree

const WaterModel := preload("res://scripts/water_model.gd")
const DT := 1.0 / 60.0
const GRAVITY := Vector2(0, 980)

var failures := 0


func _initialize() -> void:
	var water := WaterModel.new()
	var frame := Transform2D(PI / 2.0, Vector2.ZERO)
	var velocity := Vector2(150, -400)
	water.reset(frame, velocity, 0.0)
	var initial_points := water.points_local.duplicate()
	var initial_inertia := water.effective_inertia
	for tick in 60:
		velocity += GRAVITY * DT
		frame.origin += velocity * DT
		water.step(DT, frame, velocity, 0.0, GRAVITY)
	var drift := 0.0
	for i in WaterModel.COUNT:
		drift = maxf(drift, initial_points[i].distance_to(water.points_local[i]))
	_check(drift < 0.1, "Freier Fall ohne Rotation: lokale Drift %.3f px" % drift)

	# Gleiche Lage, jetzt festgehalten. Welt-unten liegt bei lokal +X.
	water.reset(frame, Vector2.ZERO, 0.0)
	for tick in 180:
		water.step(DT, frame, Vector2.ZERO, 0.0, GRAVITY)
	_check(water.model_center.x > 5.0, "Wasser sammelt sich an der unteren Seitenwand")

	var spin := 12.0
	frame = Transform2D.IDENTITY
	velocity = Vector2.ZERO
	# Die Flasche wird aus der Ruhe angedreht. Die Samples behalten ihren Impuls.
	water.reset(frame, velocity, 0.0)
	var peak_inertia := water.effective_inertia
	var contained := true
	for tick in 120:
		velocity += GRAVITY * DT
		frame = Transform2D((tick + 1) * DT * spin, frame.origin + velocity * DT)
		water.step(DT, frame, velocity, spin, GRAVITY)
		peak_inertia = maxf(peak_inertia, water.effective_inertia)
		for p in water.points_local:
			var inside := p == p.clamp(-WaterModel.WALL_LIMIT, WaterModel.WALL_LIMIT)
			contained = contained and p.is_finite() and inside
	_check(contained, "Alle Massensamples bleiben bei Rotation innerhalb der Wände")
	_check(peak_inertia > initial_inertia * 1.05, "Flip verteilt Wasser und erhöht das Modell-I")
	water.reset(Transform2D.IDENTITY, Vector2.ZERO, 0.0)
	_check(water.points_local == initial_points and is_equal_approx(water.effective_inertia, initial_inertia),
		"Reset stellt Verteilung und Trägheit wieder her")
	if failures == 0:
		print("Wassertest bestanden (Drift %.4f px, I %.1f bis %.1f)." % [drift, initial_inertia, peak_inertia])
	quit(1 if failures else 0)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)
