extends Node
## Cliente de Ollama Cloud. Todo el juego habla con la IA solo a través de chat(),
## así cambiar de proveedor (u Ollama local) no toca nada más.
##
## Uso:  var r := await AIClient.chat(messages, schema, "npc")
##       r = { ok: bool, data: Variant (JSON parseado), text: String, error: String, kind: String }
## `error` es técnico (va al registro); al jugador se le enseña `friendly_error(r)`.
## `kind`: "" | "no_key" | "network" | "auth" | "model" | "busy" | "bad" | "cancelled".

const TIMEOUT_SEC := 90.0
const MAX_RETRIES := 2  # reintentos de red (no de validación; eso lo hace ContentGenerator)
const FALLBACK_DIR := "res://data/fallback/"

var _epoch := 0  # sube con cada cancel_current(): lo que estaba en vuelo se da por cancelado


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # con el juego en pausa, las respuestas siguen llegando


## Cancela lo que la IA esté haciendo ahora («Seguir sin IA», despedirse sin esperar): quien
## esperaba recibe un fallo "cancelled" y usa su texto de respaldo, como sin conexión.
func cancel_current() -> void:
	_epoch += 1
	for http in get_children():
		if http is HTTPRequest:
			http.cancel_request()
			http.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedStringArray(), PackedByteArray())


## Una frase para el jugador (sin códigos HTTP ni jerga), a partir del resultado de chat().
static func friendly_error(r: Dictionary) -> String:
	match str(r.get("kind", "")):
		"no_key":
			return "No hay clave de la IA: el mundo usa textos de respaldo."
		"network":
			return "Sin conexión con la IA: se usan textos de respaldo."
		"auth":
			return "La clave de la IA no es válida o no tiene permiso."
		"model":
			return "El modelo de IA elegido no existe; revisa el nombre en Ajustes."
		"busy":
			return "La IA está saturada ahora mismo; prueba en un rato."
		"cancelled":
			return "Has seguido sin esperar a la IA."
		_:
			return "La IA no ha respondido bien; se usa un texto de respaldo."


func chat(messages: Array, schema: Dictionary = {}, mock_type: String = "") -> Dictionary:
	if Settings.use_mock:
		return await _mock(mock_type)
	if not Settings.has_api_key():
		return _fail("Falta la API key de Ollama Cloud (Ajustes).", "no_key")
	var epoch := _epoch

	var body := {
		"model": Settings.model,
		"messages": messages,
		"stream": false,
		"options": {"temperature": 0.9},
	}
	if not schema.is_empty():
		body["format"] = schema  # Ollama restringe la salida a este JSON schema

	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + Settings.api_key,
	])

	var last_error := {}
	for attempt in MAX_RETRIES + 1:
		if attempt > 0:
			await get_tree().create_timer(1.5 * attempt).timeout
		if epoch != _epoch:
			return _fail("cancelado", "cancelled")
		var res := await _post(Settings.endpoint, headers, JSON.stringify(body))
		if epoch != _epoch:
			return _fail("cancelado", "cancelled")
		if res.ok:
			return res
		last_error = res
		if res.get("fatal", false):
			break
	push_warning("IA: " + str(last_error.get("error", "")))
	return last_error


func _post(url: String, headers: PackedStringArray, payload: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SEC
	add_child(http)
	var err := http.request(url, headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		http.queue_free()
		return _fail("No se pudo iniciar la petición: %s" % error_string(err), "network")

	var r: Array = await http.request_completed
	http.queue_free()
	var result: int = r[0]
	var code: int = r[1]
	var text: String = (r[3] as PackedByteArray).get_string_from_utf8()

	if result != HTTPRequest.RESULT_SUCCESS:
		return _fail("Error de red (%d)." % result, "network")
	if code == 401 or code == 403:
		var f := _fail("API key inválida o sin permisos (HTTP %d)." % code, "auth")
		f["fatal"] = true
		return f
	if code == 404:
		var f := _fail("Modelo '%s' no encontrado (HTTP 404)." % Settings.model, "model")
		f["fatal"] = true
		return f
	if code < 200 or code >= 300:
		return _fail("HTTP %d: %s" % [code, text.left(300)], "busy" if code == 429 or code >= 500 else "bad")

	var envelope = JSON.parse_string(text)
	if typeof(envelope) != TYPE_DICTIONARY or not envelope.has("message"):
		return _fail("Respuesta inesperada de Ollama.", "bad")
	var content: String = envelope["message"].get("content", "")
	return {"ok": true, "data": JSON.parse_string(content), "text": content, "error": "", "kind": ""}


func _mock(mock_type: String) -> Dictionary:
	await get_tree().create_timer(0.3).timeout  # simula latencia para que la UI se comporte igual
	var path := FALLBACK_DIR + mock_type + ".json"
	if mock_type.is_empty() or not FileAccess.file_exists(path):
		return _fail("Mock sin datos para '%s'." % mock_type, "bad")
	var text := FileAccess.get_file_as_string(path)
	return {"ok": true, "data": JSON.parse_string(text), "text": text, "error": "", "kind": ""}


func _fail(msg: String, kind: String = "bad") -> Dictionary:
	return {"ok": false, "data": null, "text": "", "error": msg, "kind": kind}
