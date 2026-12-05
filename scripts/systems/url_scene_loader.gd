extends Node
## Autoload "UrlSceneLoader": solo nella build web, apre una scena demo scelta dall'indirizzo.
## Esempio: https://.../index.html?scena=demo_sistemi apre res://scenes/demo/demo_sistemi.tscn.
## Serve ai test automatici e a provare una demo sul telefono senza toccare la scena principale.
## Sono ammesse solo scene dentro res://scenes/demo/.

const DEMO_DIR: String = "res://scenes/demo"


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	var query: Variant = JavaScriptBridge.eval("window.location.search", true)
	if not query is String or query.is_empty():
		return
	var scene_name: String = ""
	for pair: String in (query as String).trim_prefix("?").split("&"):
		var parts: PackedStringArray = pair.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "scena":
			scene_name = parts[1].uri_decode()
	# Solo lettere, numeri e trattino basso: niente percorsi strani.
	if scene_name.is_empty() or not scene_name.is_valid_identifier():
		return
	var path: String = "%s/%s.tscn" % [DEMO_DIR, scene_name]
	if ResourceLoader.exists(path):
		# Rimandato: durante _ready degli autoload la scena principale non è ancora pronta.
		get_tree().change_scene_to_file.call_deferred(path)
	else:
		push_warning("UrlSceneLoader: scena demo '%s' non trovata" % scene_name)
