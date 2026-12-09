class_name InteractionSystem
extends Node
## Decide con qué interactúa el jugador al pulsar E. Las zonas (PNJs, puertas, sillas, objetos)
## solo se apuntan y se borran de una lista al entrar y salir; cada frame se elige la mejor:
## la más cercana y centrada respecto a donde miras, con línea de visión y en la misma planta.
## Así una silla no "roba" la conversación con quien tienes delante y salir de una zona no
## deja al jugador sin objetivo.
##
## Cada candidato implementa:
##   interaction_prompt() -> String     "Hablar con Marina", "Salir"…
##   interaction_point() -> Vector3     dónde está (para distancia, ángulo y visibilidad)
## y opcionalmente interaction_owner() -> Node (su cuerpo físico: no tapa su propia visibilidad).

signal target_changed(target: Node)

const MAX_ANGLE := deg_to_rad(75.0)
const CLOSE := 0.9            # tan cerca que da igual hacia dónde mires
const MAX_HEIGHT_DIFF := 2.5  # otra planta u otro interior
const PERSON_BONUS := 0.6     # a la misma distancia, una persona gana a un mueble

var player: Player
var target: Node = null

var _candidates: Array[Node] = []
var _still_t := 0.0   # cuánto llevas casi quieto (los avisos de «Examinar» solo salen así)
var _prompt: Label          # lo que harías («Hablar con Marina»)
var _card: PanelContainer   # la tarjeta del aviso: [tecla] + texto
var _key_box: HBoxContainer  # donde va la tecla (cambia si juegas con mando)
var _key_for := ""          # para qué aparato está dibujada la tecla ahora
var _marker: Panel          # un aro sobre lo que tienes elegido: E hará eso
var _layer: CanvasLayer
const STILL_TO_EXAMINE := 0.25  # s quieto para que salga «Examinar» (andando no molesta)


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_card = PanelContainer.new()
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.72
	_card.anchor_bottom = 0.72
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UITheme.box(Color(UITheme.BG, 0.72), Color(UITheme.ACCENT, 0.35), 10, 8)
	style.content_margin_left = 10
	style.content_margin_right = 14
	_card.add_theme_stylebox_override("panel", style)
	_card.visible = false
	_layer.add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_card.add_child(row)
	_key_box = HBoxContainer.new()
	row.add_child(_key_box)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", UITheme.fs("lead"))
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_prompt)
	_marker = Panel.new()
	_marker.size = Vector2(18, 18)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := UITheme.box(Color(0, 0, 0, 0), UITheme.ACCENT, 9, 0, 2)
	ring.shadow_color = Color(0, 0, 0, 0.5)
	ring.shadow_size = 2
	_marker.add_theme_stylebox_override("panel", ring)
	_marker.visible = false
	_layer.add_child(_marker)


## La tecla de usar, dibujada para el aparato con el que juegas (E o X).
func _refresh_key() -> void:
	var key := Controls.label_for("interact")
	if key == _key_for:
		return
	_key_for = key
	for c in _key_box.get_children():
		c.queue_free()
	_key_box.add_child(UITheme.keycap(key))


func add_candidate(node: Node) -> void:
	if not (node in _candidates):
		_candidates.append(node)


func remove_candidate(node: Node) -> void:
	_candidates.erase(node)


func candidates() -> Array[Node]:
	return _candidates


func _physics_process(_delta: float) -> void:
	_still_t = _still_t + _delta if Vector2(player.velocity.x, player.velocity.z).length() < 0.4 else 0.0
	var best := pick()
	if best != target:
		target = best
		target_changed.emit(target)
	var show := target != null and player.controls_enabled and player.riding == null
	_card.visible = show
	_marker.visible = false
	if not show:
		return
	_refresh_key()
	var off := _is_disabled(target)
	var text := str(target.call("interaction_prompt"))
	if off:  # se ve, pero no se puede: en gris y con el motivo
		text = "%s · %s" % [text, str(target.get("disabled_reason"))]
	_prompt.text = text
	_prompt.add_theme_color_override("font_color", UITheme.MUTED if off else UITheme.TEXT)
	_key_box.modulate.a = 0.35 if off else 1.0
	_card.modulate.a = 0.75 if _is_quiet(target) else 1.0  # examinar: más tenue
	var cam := get_viewport().get_camera_3d()
	if cam:
		var p: Vector3 = target.call("interaction_point")
		if not cam.is_position_behind(p):
			_marker.visible = true
			_marker.position = cam.unproject_position(p) - _marker.size / 2.0
			_marker.modulate = Color(1, 1, 1, 0.4) if off else Color.WHITE


static func _is_disabled(c: Node) -> bool:
	return c.has_method("shows_disabled") and bool(c.call("shows_disabled"))


## El mejor candidato ahora mismo (o null). Público para los tests.
func pick() -> Node:
	_candidates = _candidates.filter(func(c): return is_instance_valid(c) and c.is_inside_tree())
	var head := player.global_position + Vector3(0, 1.5, 0)
	var forward := player.view_forward()
	var best: Node = null
	var best_score := INF
	for c in _candidates:
		if c.has_method("can_interact") and not c.call("can_interact") and not _is_disabled(c):
			continue
		var p: Vector3 = c.call("interaction_point")
		if absf(p.y - player.global_position.y - 1.0) > MAX_HEIGHT_DIFF:
			continue
		var flat := Vector3(p.x - head.x, 0, p.z - head.z)
		var d := flat.length()
		var angle := 0.0 if d < 0.01 else forward.angle_to(flat / d)
		if angle > MAX_ANGLE and d > CLOSE:
			continue
		if _is_quiet(c) and (_still_t < STILL_TO_EXAMINE or d > 2.0 or angle > deg_to_rad(22.0)):
			continue  # examinar: solo si te paras a mirar algo de cerca (andando no molesta)
		if not _visible(head, p, c):
			continue
		var score := d + angle * 1.6 - (PERSON_BONUS if c is TownNPC else 0.0) - float(c.get("pick_priority") if c.get("pick_priority") != null else 0.0)
		if score < best_score:
			best_score = score
			best = c
	return best


static func _is_quiet(c: Node) -> bool:
	return c != null and str(c.name).begins_with("Examinar")


## Nada sólido entre la cabeza del jugador y el objetivo (salvo el propio objetivo).
func _visible(from: Vector3, to: Vector3, c: Node) -> bool:
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	if hit.position.distance_to(to) < 0.7:
		return true  # choca con lo que hay justo en el objetivo (el mueble, la fachada de la puerta)
	var own: Node = c.call("interaction_owner") if c.has_method("interaction_owner") else c
	var n: Node = hit.collider
	while n != null:
		if n == own or n == c:
			return true
		n = n.get_parent()
	return false
