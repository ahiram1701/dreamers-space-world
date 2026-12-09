class_name PauseMenu
extends CanvasLayer
## Pausa (Esc). La partida se guarda sola en cada cambio, así que salir nunca pierde nada.
## Aquí está la lista completa de controles (teclado y mando): en el juego no se ven.

signal opened
signal closed

## Lo que hace cada acción, para la tabla de controles (el orden es el de la tabla). ["#", título]
## empieza un apartado. Lo que no tiene botón en el mando sale como «—».
const ACTIONS := [
	["#", "A pie"],
	["move_forward", "Moverse", "WASD", "Stick izquierdo"], ["run", "Correr", "", ""], ["walk_toggle", "Pasear (andar despacio) / paso normal", "", "Stick a medias"], ["jump", "Saltar", "", ""],
	["", "Mirar", "Ratón", "Stick derecho"], ["zoom_in", "Acercar / alejar la cámara (al mínimo, primera persona)", "Rueda", "Cruceta ↑ ↓"],
	["interact", "Hablar, entrar, sentarse, subir a una barca, recoger", "", ""],
	["grab", "Coger / dejar lo que está suelto (una silla, una caja); lo pesado se empuja andando", "", "Cruceta →"],
	["throw", "Lanzar lo que llevas", "Clic", "Cruceta ←"],
	["act", "Hacer cualquier cosa: escríbela y tu personaje la hace", "", ""],
	["inventory", "Cuaderno: objetos, encargos, diario y personas", "", ""],
	["phone", "Celular: mensajes, llamadas, banco y mapa", "", ""], ["anchor", "Ancla (tras El Despertar)", "", ""],
	["status", "Ver cómo estás (mantener): comida, agua, descanso…", "", ""],
	["choice_1", "Elegir respuesta en una conversación", "1 – 4", "Cruceta y A"], ["pause", "Pausa", "", ""],
	["fullscreen", "Pantalla completa / ventana", "F11", "—"],
	["#", "Conduciendo"],
	["", "Acelerar, frenar y girar", "WASD", "Gatillos y stick izquierdo"],
	["horn", "Claxon", "", ""],
	["interact", "Bajarte del vehículo", "", ""],
	["#", "En la nave"],
	["", "Apuntar y empujar", "Ratón · W/S · A/D", "Sticks"],
	["jump", "Subir", "", ""], ["descend", "Bajar", "", ""],
	["run", "Crucero (más rápido)", "", ""], ["ship_brake", "Frenar en seco", "", ""],
	["next_target", "Cambiar de destino", "", ""], ["map", "Mapa del sistema", "", ""],
	["autopilot", "Piloto automático al destino", "", ""], ["cockpit_view", "Vista de cabina o de fuera", "", ""],
	["flight_assist", "Asistencia de vuelo (amortiguar la inercia)", "", ""],
	["interact", "Aterrizar o acoplarte", "", ""],
]

var _root: Control
var _menu: VBoxContainer
var _controls: PanelContainer
var _info: Label


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	_root.add_child(margin)
	var stack := HBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 24)
	margin.add_child(stack)

	var panel := PanelContainer.new()
	UIStyle.apply(panel)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.add_child(panel)
	_menu = VBoxContainer.new()
	_menu.custom_minimum_size.x = 340
	_menu.add_theme_constant_override("separation", 10)
	panel.add_child(_menu)
	var title := Label.new()
	title.text = "Pausa"
	title.add_theme_font_size_override("font_size", UITheme.fs("display"))
	title.add_theme_font_override("font", UITheme.font_bold)
	_menu.add_child(title)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_color_override("font_color", UITheme.MUTED)
	_info.add_theme_font_size_override("font_size", UITheme.fs("small"))
	_menu.add_child(_info)
	_menu.add_child(HSeparator.new())
	_button(_menu, "Continuar", close)
	_button(_menu, "Controles", _toggle_controls)
	_button(_menu, "Tu aspecto", _appearance)
	_button(_menu, "Ajustes", _settings)
	_button(_menu, "Salir al menú principal", func(): WorldDB.flush(); Travel.go("res://scenes/main_menu/MainMenu.tscn"))

	_controls = PanelContainer.new()
	UIStyle.apply(_controls)
	_controls.size_flags_vertical = Control.SIZE_FILL
	_controls.visible = false
	stack.add_child(_controls)


func is_open() -> bool:
	return _root.visible


## Con el juego en pausa el resto de la interfaz está parado: Esc / B / Menú cierran desde aquí.
func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible or event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		if _controls.visible:
			UIAnim.hide(_controls)  # primero se cierra la tabla de controles
		else:
			close()


func toggle() -> void:
	if _root.visible:
		close()
	else:
		open()


func open() -> void:
	var where := Travel.location_name(GameState.current_location())
	var who: String = str(WorldDB.get_state("profile", {}).get("name", "")).strip_edges()
	_info.text = "%s%s\n%s, %s" % [(who + " · ") if not who.is_empty() else "", where, WorldClock.weekday().capitalize(), WorldClock.text()]
	if GameState.is_awakened():
		_info.text += "\nRumbo a casa: faltan %d saltos · Mundos recorridos: %d" % [maxi(0, GameState.FRAGMENTS_NEEDED - GameState.fragments()), TimelineManager.depth()]
	WorldDB.flush()  # al pausar, todo queda escrito
	_info.text += "\nPartida guardada."
	if Settings.use_mock or not Settings.has_api_key():
		_info.text += "\nSin IA: textos de respaldo (Ajustes → IA)."
	_controls.visible = false
	UIAnim.show(_root, Vector2.ZERO)
	_menu.get_child(3).grab_focus.call_deferred()
	opened.emit()


func close() -> void:
	UIAnim.hide(_root)
	closed.emit()


func _focus_menu() -> void:
	_menu.get_child(3).grab_focus.call_deferred()


func _toggle_controls() -> void:
	if _controls.visible:
		UIAnim.hide(_controls)
		return
	for c in _controls.get_children():
		c.queue_free()
	var scroll := ScrollContainer.new()  # la tabla entera se desplaza si la ventana es baja
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = 600
	_controls.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	var title := Label.new()
	title.text = "Controles"
	title.add_theme_font_size_override("font_size", UITheme.fs("title"))
	title.add_theme_font_override("font", UITheme.font_bold)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for h in ["", "Teclado y ratón", "Mando"]:
		var l := Label.new()
		l.text = h
		l.add_theme_color_override("font_color", UITheme.MUTED)
		l.add_theme_font_size_override("font_size", UITheme.fs("small"))
		grid.add_child(l)
	var pad := Controls.using_gamepad
	for a in ACTIONS:
		if a[0] == "#":  # apartado: título y dos celdas vacías (la rejilla va de tres en tres)
			var head := Label.new()
			head.text = a[1]
			head.add_theme_font_override("font", UITheme.font_bold)
			head.add_theme_color_override("font_color", UITheme.ACCENT)
			grid.add_child(head)
			grid.add_child(Control.new())
			grid.add_child(Control.new())
			continue
		var what := Label.new()
		what.text = a[1]
		what.custom_minimum_size.x = 300
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(what)
		Controls.using_gamepad = false
		grid.add_child(_key_cell(a[2] if not a[2].is_empty() else Controls.label_for(a[0])))
		Controls.using_gamepad = true
		var pad_text: String = a[3] if not a[3].is_empty() else (Controls.label_for(a[0]) if Controls.BUTTONS.has(a[0]) else "—")
		grid.add_child(_key_cell(pad_text))
	Controls.using_gamepad = pad
	UIAnim.show(_controls, Vector2(16, 0))


func _key_cell(text: String) -> Control:
	var c := HBoxContainer.new()
	var k := UITheme.keycap(text)
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # en filas de varias líneas, la tecla no se estira
	c.add_child(k)
	return c


func _appearance() -> void:
	_root.visible = false
	var creator := CharacterCreator.new()
	creator.mode = "body"  # solo el cuerpo: la ropa y el pelo se cambian en el mundo
	creator.look = PlayerLook.current().merged({"figure": PlayerLook.current().get("figure", "masculine")}, true)
	add_child(creator)
	creator.done.connect(func(look: Dictionary, _n: String):
		var now := PlayerLook.current()
		for k in ["figure", "skin", "height", "body"]:
			if look.has(k):
				now[k] = look[k]
		if look.figure != PlayerLook.current().get("figure", ""):
			now["hair"] = AssetLibrary.HAIRSTYLES[look.figure][0][0]  # el peinado depende del modelo
		PlayerLook.save(now)
		for p in get_tree().get_nodes_in_group("player"):
			p.rebuild_look()
		_root.visible = true)
	creator.cancelled.connect(func():
		_root.visible = true
		_focus_menu())


func _settings() -> void:
	_root.visible = false
	var s := SettingsPanel.new()
	add_child(s)
	s.closed.connect(func():
		_root.visible = true
		_focus_menu())


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 42
	b.pressed.connect(action)
	parent.add_child(b)
	return b
