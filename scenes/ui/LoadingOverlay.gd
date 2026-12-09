class_name LoadingOverlay
extends CanvasLayer
## Pantalla de espera: mientras se carga un lugar (`Travel.go`, con barra de progreso) o mientras la
## IA trabaja (generar el Despertar, calcular un salto), con el tiempo que lleva. Si la IA tarda más de
## la cuenta se ofrece seguir sin ella (la petición en curso usa el texto de respaldo).
## Con `tunnel = true` muestra el túnel del salto en lugar del fondo liso.

signal skip_ai_requested

const SLOW_AFTER := 20.0  # s: a partir de aquí, «tarda más de lo normal» y el botón de seguir sin IA

const TUNNEL_SHADER := preload("res://scenes/ui/tunnel.gdshader")

var _bg: ColorRect
var _tunnel: ColorRect
var _label: Label
var _detail: Label
var _t := 0.0
var _messages: PackedStringArray = []
var _tip: Label
var _bar: ProgressBar
var _wait: Label
var _skip: Button
var _ai := false  # ¿esperando a la IA? (cuenta el tiempo y ofrece seguir sin ella)

## Consejos que se ven mientras esperas.
const TIPS := [
	"Con %s puedes hacer cualquier cosa: escríbela y tu personaje la hace. El mundo reacciona.",
	"La gente recuerda lo que haces, lo cuenta a otros y te trata en consecuencia.",
	"Si alguien te cobra, paga con el botón Pagar o diciéndoselo. Sin dinero no se compra.",
	"Tienes hambre, sed, sueño e higiene: come, bebe, duerme en una cama y dúchate en casa.",
	"Lo que pidas con sentido puede aparecer y quedarse: un fontanero, una panadería…",
	"En el Cuaderno (%s) están tus objetos, encargos, el diario y la gente que conoces.",
	"La rueda del ratón acerca la cámara; al máximo, ves con los ojos de tu personaje.",
	"Cada mundo es único: tus decisiones moldean el multiverso que se genera después.",
]


func _ready() -> void:
	layer = 30
	visible = false
	_bg = ColorRect.new()
	_bg.color = Color(0.02, 0.03, 0.08, 0.92)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	_tunnel = ColorRect.new()
	_tunnel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = TUNNEL_SHADER
	_tunnel.material = mat
	_tunnel.visible = false
	add_child(_tunnel)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", UITheme.fs("title"))
	_label.add_theme_constant_override("outline_size", 8)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_label)
	_detail = Label.new()
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	_detail.add_theme_constant_override("outline_size", 6)
	_detail.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_detail)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(320, 6)
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.visible = false
	box.add_child(_bar)
	_wait = Label.new()
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.add_theme_color_override("font_color", UITheme.MUTED)
	_wait.add_theme_font_size_override("font_size", UITheme.fs("small"))
	box.add_child(_wait)
	_skip = Button.new()
	_skip.text = "Seguir sin IA"
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip.visible = false
	_skip.pressed.connect(func():
		_skip.disabled = true
		_wait.text = "Usando el texto de respaldo…"
		AIClient.cancel_current()
		skip_ai_requested.emit())
	box.add_child(_skip)
	_tip = Label.new()
	_tip.anchor_left = 0.15
	_tip.anchor_right = 0.85
	_tip.anchor_top = 1.0
	_tip.anchor_bottom = 1.0
	_tip.offset_top = -90
	_tip.offset_bottom = -40
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_color_override("font_color", UITheme.MUTED)
	_tip.add_theme_font_size_override("font_size", UITheme.fs("body"))
	add_child(_tip)


## messages: frases que van rotando abajo ("Calculando trayectoria…", …). `ai`: es una espera de la
## IA (se cuenta el tiempo y, si tarda, se puede seguir sin ella); si no, es una carga con barra.
func show_loading(title: String, messages: PackedStringArray = [], tunnel: bool = false, ai: bool = true) -> void:
	_label.text = title
	_ai = ai
	_bar.visible = not ai
	_bar.value = 0.0
	_wait.text = ""
	_skip.visible = false
	_skip.disabled = false
	_messages = messages
	_detail.text = messages[0] if not messages.is_empty() else ""
	_tunnel.visible = tunnel
	_bg.visible = not tunnel
	_t = 0.0
	_tip.text = _tip_text()
	visible = true


func hide_loading() -> void:
	visible = false


## Progreso de una carga (0..1).
func set_progress(p: float) -> void:
	_bar.visible = true
	_bar.value = clampf(p, 0.0, 1.0)


func _tip_text() -> String:
	var tip: String = TIPS[randi() % TIPS.size()]
	if tip.contains("%s"):
		tip = tip % Controls.label_for("act" if tip.begins_with("Con") else "inventory")
	return "Consejo: " + tip


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _ai:
		var clock := "%d:%02d" % [int(_t) / 60, int(_t) % 60]
		if _t >= SLOW_AFTER:
			if not _skip.disabled:
				_wait.text = "Tarda más de lo normal (%s). Puedes esperar o seguir sin IA." % clock
			_skip.visible = true
		else:
			_wait.text = "Esperando a la IA… %s" % clock
	if int(_t) % 7 == 0 and int(_t - delta) % 7 != 0:
		_tip.text = _tip_text()
	if _messages.is_empty():
		return
	_detail.text = _messages[int(_t / 2.2) % _messages.size()] + ".".repeat(int(_t * 2.0) % 4)
