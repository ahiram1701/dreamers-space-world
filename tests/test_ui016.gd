extends SceneTree
## v0.16.0: una interfaz que se entiende sola.
##  - Ninguna tecla escrita a mano: los avisos dicen la tecla (o el botón del mando) de verdad.
##  - Con mando o teclado siempre hay algo elegido (menú, ajustes, Ancla, pausa, decisiones).
##  - Esc cierra lo de arriba (baúl, ajustes desde la pausa, creador de personaje).
##  - La pausa lo para todo; al seguir, todo sigue.
##  - Ajustes: se ven al momento y «Descartar» lo deja como estaba (también la música).
##  - Avisos: los repetidos se cuentan (×5) y nunca hay más de tres.
##  - Letra: nada por debajo de 15 px (salvo el contador de FPS); la fuente es la del juego.
##  - Lo que no se puede usar se ve (en gris, con el motivo) y E no lo usa.
##  - La IA: sus errores se dicen en palabras de jugador.
##  - Cambiar de escena enseña la pantalla de carga y llega.
##   godot --headless --path . -s tests/test_ui016.gd

var _failed := 0
var _town: Node3D
var _ui
var _player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var db = root.get_node("/root/WorldDB")
	var settings = root.get_node("/root/Settings")
	settings.use_mock = true
	var updates_before: bool = settings.auto_check_updates
	settings.auto_check_updates = false  # (el menú no sale a internet en la prueba)
	var previous_last: String = db.last_world_id()
	var world_id: String = db.create_world("Prueba de la interfaz")
	root.get_node("/root/WorldClock").set_hour(12.0)
	_town = load("res://scenes/act0_town/Act0Town.tscn").instantiate()
	root.add_child(_town)
	current_scene = _town
	for i in 12:
		await process_frame
	_ui = _town.get("_ui")
	_player = _town.get("_player")

	await _font_and_keys()
	await _disabled_things()
	await _notices()
	await _focus_and_escape()
	await _pause_freezes()
	await _settings_discard()
	_ai_errors()
	await _loading_screen()

	db.delete_world(world_id)
	db.set_last_world_id(previous_last)
	settings.auto_check_updates = updates_before
	print("\n%s" % ("TODO OK" if _failed == 0 else "%d FALLOS" % _failed))
	for _settle in 20:
		await process_frame
	quit(_failed)


# --- Letra y teclas ---------------------------------------------------------------------------

func _texts(node: Node) -> Array:
	var out := []
	for c in node.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is Label or c is Button:
			out.append(str(c.text))
		elif c is RichTextLabel:
			out.append(c.get_parsed_text())
	return out


func _font_and_keys() -> void:
	var theme = root.get_node("/root/UITheme")
	_expect(theme.font is FontFile and str(theme.font.get_font_name()).contains("Atkinson"), "la letra es la del juego (Atkinson Hyperlegible), no la del sistema")
	_expect(not theme.font.fallbacks.is_empty(), "con la del sistema detrás, para los signos que no tenga")

	# Teclas: ningún texto a la vista con una tecla escrita a mano
	_ui.inventory.open()
	await process_frame
	var bad := _texts(_town).filter(func(t): return RegEx.create_from_string("\\[[ETF]\\]|\\((E|T|F)\\)|[Pp]ulsa [ETF]\\b").search(t) != null and not t.contains("(%s)" % root.get_node("/root/Controls").label_for("interact")))
	_ui.inventory.close()
	_expect(bad.is_empty(), "ningún aviso con una tecla escrita a mano %s" % [bad])

	# Con mando, el aviso de usar enseña su botón; con teclado, su tecla
	var controls = root.get_node("/root/Controls")
	var inter = _player.interaction
	controls.using_gamepad = true
	inter.call("_refresh_key")
	await process_frame
	_expect(_keycap_text(inter) == "X", "con mando, el aviso de usar dice X («%s»)" % _keycap_text(inter))
	controls.using_gamepad = false
	inter.call("_refresh_key")
	await process_frame
	_expect(_keycap_text(inter) == "E", "con teclado, dice E")
	_expect(controls.label_for("run") == "Mayús" and controls.label_for("pause") == "Esc", "las teclas se nombran en español (%s, %s)" % [controls.label_for("run"), controls.label_for("pause")])
	_expect(controls.label_for("autopilot") != controls.label_for("grab"), "coger y el piloto automático ya no comparten tecla")

	# Letra: nada que se lea por debajo de 15 px (salvo el contador de FPS)
	_ui.pause.open()
	await process_frame
	var small := []
	var foreign := []
	var fps: Label = _ui.hud.get("_fps")
	for c in _town.find_children("*", "Control", true, false):
		if c == fps or not (c is Label or c is Button) or not c.is_visible_in_tree():
			continue
		if c.get_theme_font_size("font_size") < 15:
			small.append("%s (%d)" % [str(c.text).left(30), c.get_theme_font_size("font_size")])
		var f: Font = c.get_theme_font("font")
		if f != theme.font and f != theme.font_bold:
			foreign.append(str(c.text).left(30))
	_ui.pause.close()
	await process_frame
	_expect(small.is_empty(), "ningún texto por debajo de 15 px %s" % [small])
	# Dentro de una CanvasLayer (HUD, pausa…) el tema no se hereda solo: todo debe llevar la letra del juego
	_expect(foreign.is_empty(), "todo el texto del juego usa su letra, también en el HUD y la pausa %s" % [foreign.slice(0, 5)])


func _keycap_text(inter) -> String:
	var box: Node = inter.get("_key_box")
	for k in box.get_children():
		if not k.is_queued_for_deletion():
			return str(k.find_children("*", "Label", true, false)[0].text)
	return ""


# --- Lo que se ve pero no se puede usar --------------------------------------------------------

func _disabled_things() -> void:
	var used := [false]
	var fwd := -(_player.get("_yaw") as Node3D).global_basis.z
	fwd.y = 0.0
	var it = load("res://scripts/world/Interactable.gd").create(_town, _player.global_position + fwd.normalized() * 1.0 + Vector3(0, 1.0, 0), 1.5, "Recoger moras", func(_p): used[0] = true)
	it.enabled = false
	it.disabled_reason = "Sin fruto"
	for i in 6:
		await physics_frame
	var inter = _player.interaction
	_expect(inter.pick() == it, "lo que no se puede usar sigue saliendo si dice por qué")
	_expect(str((inter.get("_prompt") as Label).text).contains("Sin fruto"), "y el aviso dice el motivo («%s»)" % (inter.get("_prompt") as Label).text)
	it.use(_player)
	_expect(not used[0], "pero E no lo usa")
	it.disabled_reason = ""
	for i in 3:
		await physics_frame
	_expect(inter.pick() != it, "sin motivo, ni aparece")
	it.queue_free()
	await physics_frame


# --- Avisos ------------------------------------------------------------------------------------

func _notices() -> void:
	var hud = _ui.hud
	var notes: VBoxContainer = hud.get("_notes")
	for c in notes.get_children():
		c.queue_free()
	await process_frame
	for i in 5:
		hud.notify("Te pica la nariz", "info")
	await process_frame
	var cards := notes.get_children().filter(func(c): return not c.is_queued_for_deletion())
	_expect(cards.size() == 1 and str((cards[0].get_meta("label") as Label).text).ends_with("×5"), "cinco veces el mismo aviso: una tarjeta «×5»")
	for i in 6:
		hud.notify("Aviso distinto %d" % i, "item")
		await process_frame
	cards = notes.get_children().filter(func(c): return not c.is_queued_for_deletion())
	_expect(cards.size() <= 3, "nunca más de tres a la vez (%d)" % cards.size())
	await process_frame
	hud.notify("Compras una barra de pan", "item")
	hud.notify("−2 €", "money")
	cards = notes.get_children().filter(func(c): return not c.is_queued_for_deletion())
	var last: Label = cards[-1].get_meta("label")
	_expect(last.text.contains("pan") and last.text.contains("2 €"), "el dinero va con lo que lo causó, en la misma tarjeta («%s»)" % last.text)


# --- Foco y Esc ----------------------------------------------------------------------------------

func _esc() -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = "pause"
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame
	await create_timer(0.3).timeout  # (los paneles se cierran con un fundido de 0.18 s)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _focus_and_escape() -> void:
	# El Ancla: el primer destino, elegido
	_ui.anchor.open()
	await process_frame
	await process_frame
	var f := _focus()
	_expect(f != null and f.is_visible_in_tree(), "al abrir el Ancla hay algo elegido (%s)" % [f.get("text") if f else null])
	_ui.anchor.close()
	await process_frame

	# El baúl se cierra con Esc
	_ui.stash.open("test_baul", "Baúl de prueba")
	await process_frame
	await process_frame
	_expect(_focus() != null, "al abrir el baúl hay algo elegido")
	await _esc()
	_expect(not _ui.stash.is_open(), "y Esc lo cierra")
	await process_frame

	# La pausa: Continuar elegido; Ajustes desde la pausa: la pestaña; Esc vuelve a la pausa
	await _esc()
	_expect(_ui.pause.is_open(), "Esc abre la pausa")
	await process_frame
	_expect(_focus() is Button, "con Continuar elegido")
	_ui.pause.call("_settings")
	for i in 3:
		await process_frame
	_expect(_focus() is TabBar, "en Ajustes, las pestañas elegidas (izq./der. cambian)")
	await _esc()
	await process_frame
	var still_settings := root.find_children("*", "SettingsPanel", true, false).filter(func(s): return not s.is_queued_for_deletion())
	_expect(still_settings.is_empty() and _ui.pause.is_open(), "Esc cierra los ajustes y vuelve a la pausa")
	await _esc()
	_expect(not _ui.pause.is_open(), "y otra vez Esc sigue jugando")

	# Decisiones: la primera opción, elegida solo cuando el texto ya está entero
	var panel = load("res://scenes/ui/NarrativePanel.gd").new()
	root.add_child(panel)
	panel.present("Un texto largo " .repeat(20), "¿Qué haces?", ["Una", "Otra"])
	await process_frame
	await process_frame
	_expect(_focus() == null or not panel.is_ancestor_of(_focus()), "mientras se escribe el texto, ninguna opción elegida (Espacio no elige sin leer)")
	panel.call("_skip")
	await process_frame
	await process_frame
	_expect(_focus() != null and panel.is_ancestor_of(_focus()), "con el texto entero, la primera opción elegida")
	panel.queue_free()

	# El creador de personaje: Esc es volver
	var creator = load("res://scenes/main_menu/CharacterCreator.gd").new()
	var cancelled := [false]
	creator.cancelled.connect(func(): cancelled[0] = true)
	root.add_child(creator)
	for i in 3:
		await process_frame
	await _esc()
	_expect(cancelled[0], "en el creador de personaje, Esc vuelve atrás")


# --- La pausa ------------------------------------------------------------------------------------

func _pause_freezes() -> void:
	var npc: Node3D = _town.get("_npcs").values()[0]
	npc.set("talking", false)
	npc.global_position = _player.global_position + Vector3(4, 0, 4)
	npc.call("walk_to", npc.global_position + Vector3(10, 0, 0))
	for i in 20:
		await physics_frame
	_ui.pause.open()
	await process_frame
	_expect(paused, "al pausar, el juego se para entero")
	var at := npc.global_position
	for i in 30:
		await physics_frame
	_expect(npc.global_position.distance_to(at) < 0.01, "y la gente no se mueve detrás del menú")
	_ui.pause.close()
	await process_frame
	_expect(not paused, "al seguir, sigue todo")
	at = npc.global_position
	for i in 30:
		await physics_frame
	_expect(npc.global_position.distance_to(at) > 0.05, "y la gente vuelve a andar")


# --- Ajustes ---------------------------------------------------------------------------------------

func _settings_discard() -> void:
	var settings = root.get_node("/root/Settings")
	var music_before: float = settings.music_volume
	var text_before: float = settings.text_scale
	var panel = load("res://scenes/ui/SettingsPanel.gd").open_on(_town, "IA")
	for i in 3:
		await process_frame
	var tabs: TabContainer = panel.get("_tabs")
	_expect(tabs.get_tab_title(tabs.current_tab) == "IA", "desde un error de la IA, se abre en la pestaña IA")
	(panel.get("_music") as HSlider).value = 0.05 if music_before > 0.5 else 0.95
	(panel.get("_text_scale") as HSlider).value = 1.3
	await process_frame
	_expect(not is_equal_approx(settings.music_volume, music_before) and is_equal_approx(settings.text_scale, 1.3), "lo que tocas se ve al momento")
	panel.call("_request_close")
	await process_frame
	var ask: ConfirmationDialog = panel.get("_ask")
	_expect(ask.visible, "al cerrar con cambios, pregunta si guardarlos")
	panel.call("_discard")
	await process_frame
	_expect(is_equal_approx(settings.music_volume, music_before) and is_equal_approx(settings.text_scale, text_before), "y «Descartar» lo deja todo como estaba, música incluida")


# --- La IA ------------------------------------------------------------------------------------------

func _ai_errors() -> void:
	var ai = root.get_node("/root/AIClient")
	var bad := []
	for kind in ["no_key", "network", "auth", "model", "busy", "bad", "cancelled", ""]:
		var t: String = ai.friendly_error({"kind": kind, "error": "HTTP 500: {\"error\": \"internal\"}"})
		if t.contains("HTTP") or RegEx.create_from_string("\\d{3}").search(t) != null or t.length() < 10:
			bad.append(t)
	_expect(bad.is_empty(), "los errores de la IA se dicen en palabras de jugador, sin códigos %s" % [bad])


# --- Pantalla de carga ---------------------------------------------------------------------------------

func _loading_screen() -> void:
	var travel = root.get_node("/root/Travel")
	var menu_path := "res://scenes/main_menu/MainMenu.tscn"
	travel.go(menu_path)
	await process_frame
	var overlay = travel.get("_overlay")
	_expect(overlay != null and overlay.visible, "cambiar de escena enseña la pantalla de carga")
	for i in 600:
		await process_frame
		if not travel.going:
			break
	_expect(current_scene != null and current_scene.scene_file_path == menu_path and not overlay.visible, "y llega (y la quita)")
	await process_frame
	await process_frame
	var f := _focus()
	_expect(f is Button and f.is_visible_in_tree(), "en el menú, con mando o teclado hay un botón elegido («%s»)" % [f.get("text") if f else null])


func _expect(cond: bool, msg: String) -> void:
	print(("  ✔ " if cond else "  ✘ ") + msg)
	if not cond:
		_failed += 1
