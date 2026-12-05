extends SceneTree
## Genera la grafica segnaposto, il TileSet e la mappa di prova.
## Serve solo finché non arrivano gli asset definitivi: dopo si lavora nell'editor.
##
## Uso (dalla cartella del progetto), in due fasi perché Godot deve importare i PNG:
##   godot --headless --script res://tools/genera_segnaposto.gd -- immagini
##   godot --headless --import
##   godot --headless --script res://tools/genera_segnaposto.gd -- risorse
##
## ATTENZIONE: la fase "risorse" sovrascrive la mappa scenes/levels/snowy_valley.tscn.

const TILE := 64
const TILES_PNG := "res://assets/tiles/winter_tiles.png"
const TILESET_PATH := "res://assets/tiles/winter_tileset.tres"
const LEVEL_PATH := "res://scenes/levels/snowy_valley.tscn"

# Coordinate nell'atlas (celle da 64 px).
const NEVE := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const SENTIERO := Vector2i(3, 0)
const ACQUA := Vector2i(0, 1)
const ROCCIA := Vector2i(1, 1)
const CESPUGLIO := Vector2i(2, 1)
const ABETE := Vector2i(3, 1) # occupa due celle in altezza: (3,1) e (3,2)

# Legenda della mappa:
#  . neve   = sentiero   ~ acqua   T abete   R roccia   b cespuglio (passabile)
#  P partenza del giocatore   E nemico
const MAPPA := [
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
	"TTT.....T........TTT.....~~~TT",
	"TT..R.......E.........~~~~~~TT",
	"TT......TT.....b....~~~~~~~~TT",
	"TT.b...TTT....R.....~~~~~~~TTT",
	"TTT.........===......~~~~~TTTT",
	"TT...R.....==..........R...TTT",
	"TT........==.......T.....b..TT",
	"TT..TT...==.......TTT..E....TT",
	"TT..T...==.........T........TT",
	"TT.....==.....R.............TT",
	"TT....==............b....R..TT",
	"TT~~..=.......TT............TT",
	"TT~~~.=......TTT.....R......TT",
	"TT~~~.=.......T.............TT",
	"TT~~..=..b...........TT.....TT",
	"TT....==.............TTT....TT",
	"TT.....=====.....R....T..E..TT",
	"TTT........==...............TT",
	"TT..R.......==.......b......TT",
	"TT...........==.............TT",
	"TT....TT......==.....R...T..TT",
	"TT...TTT.......=.........TT.TT",
	"TT....T........=..E.........TT",
	"TT.......R.....=............TT",
	"TT.b...........P.......~~~..TT",
	"TT.............=......~~~~~.TT",
	"TT...T.........=..R...~~~~..TT",
	"TT..TTT........=.......~~...TT",
	"TT...T...R.....=..........b.TT",
	"TT.............=....TT......TT",
	"TTT..b.........=...TTT..R..TTT",
	"TTTT...........=....T.....TTTT",
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
	"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 2026
	var fase: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	match fase:
		"immagini":
			_genera_immagini()
		"risorse":
			_genera_tileset()
			_genera_livello()
		_:
			push_error("Specificare la fase: immagini oppure risorse")
	quit()


# --- Immagini -----------------------------------------------------------------

func _genera_immagini() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/tiles")
	DirAccess.make_dir_recursive_absolute("res://assets/sprites")
	_immagine_tiles().save_png(TILES_PNG)
	_immagine_giocatore().save_png("res://assets/sprites/player.png")
	_immagine_nemico().save_png("res://assets/sprites/frost_raider.png")
	_immagine_pulsante(false).save_png("res://assets/sprites/attack_button.png")
	_immagine_pulsante(true).save_png("res://assets/sprites/attack_button_pressed.png")
	print("Immagini generate.")


func _immagine_tiles() -> Image:
	var img := Image.create(TILE * 4, TILE * 3, false, Image.FORMAT_RGBA8)
	# Neve: tre varianti con piccole macchie e scintillii.
	var base_neve := [Color("e6edf4"), Color("e5ecf3"), Color("e7eef4")]
	for i in 3:
		var o := Vector2i(i * TILE, 0)
		_rett(img, o, Vector2i(TILE, TILE), base_neve[i])
		for n in 10:
			var p := o + Vector2i(_rng.randi_range(4, TILE - 8), _rng.randi_range(4, TILE - 8))
			_ellisse(img, Vector2(p), Vector2(_rng.randf_range(3, 7), _rng.randf_range(1.5, 3)), Color("d3deea"))
		for n in 6:
			img.set_pixelv(o + Vector2i(_rng.randi_range(2, TILE - 3), _rng.randi_range(2, TILE - 3)), Color.WHITE)
		if i == 2:
			# Ciuffi d'erba secca che spuntano dalla neve.
			for n in 3:
				var c := o + Vector2i(_rng.randi_range(10, TILE - 10), _rng.randi_range(10, TILE - 10))
				for k in 3:
					_linea(img, Vector2(c), Vector2(c) + Vector2(k * 2 - 2, -5), Color("9a8f6a"))
	# Sentiero di neve battuta.
	var os := Vector2i(3 * TILE, 0)
	_rett(img, os, Vector2i(TILE, TILE), Color("cfc7b8"))
	for n in 14:
		var p := os + Vector2i(_rng.randi_range(3, TILE - 6), _rng.randi_range(3, TILE - 6))
		_ellisse(img, Vector2(p), Vector2(_rng.randf_range(2, 5), _rng.randf_range(1, 3)), Color("b8ae9c"))
	for n in 8:
		img.set_pixelv(os + Vector2i(_rng.randi_range(2, TILE - 3), _rng.randi_range(2, TILE - 3)), Color("e4ddd0"))
	# Acqua gelida con riflessi.
	var oa := Vector2i(0, TILE)
	_rett(img, oa, Vector2i(TILE, TILE), Color("2f5f7f"))
	for n in 6:
		var y := _rng.randi_range(6, TILE - 6)
		var x := _rng.randi_range(4, TILE - 24)
		_linea(img, Vector2(oa + Vector2i(x, y)), Vector2(oa + Vector2i(x + _rng.randi_range(8, 18), y)), Color("5b8fae"))
	# Roccia con un po' di neve sopra.
	var orc := Vector2i(TILE, TILE)
	_rett(img, orc, Vector2i(TILE, TILE), Color(0, 0, 0, 0))
	_ellisse(img, Vector2(orc) + Vector2(32, 50), Vector2(27, 9), Color(0.2, 0.25, 0.32, 0.35))
	_ellisse(img, Vector2(orc) + Vector2(32, 36), Vector2(26, 20), Color("4d535c"))
	_ellisse(img, Vector2(orc) + Vector2(30, 32), Vector2(23, 17), Color("6f7680"))
	_ellisse(img, Vector2(orc) + Vector2(25, 27), Vector2(11, 7), Color("8e959e"))
	_ellisse(img, Vector2(orc) + Vector2(29, 21), Vector2(14, 5), Color("eef3f8"))
	# Cespuglio basso innevato (decorativo, si può attraversare).
	var oc := Vector2i(2 * TILE, TILE)
	_rett(img, oc, Vector2i(TILE, TILE), Color(0, 0, 0, 0))
	_ellisse(img, Vector2(oc) + Vector2(32, 44), Vector2(20, 7), Color(0.2, 0.25, 0.32, 0.3))
	for c in [Vector2(24, 36), Vector2(40, 36), Vector2(32, 30)]:
		_ellisse(img, Vector2(oc) + c, Vector2(11, 9), Color("3b5d4b"))
	_ellisse(img, Vector2(oc) + Vector2(31, 27), Vector2(9, 4), Color("eef3f8"))
	# Abete innevato: 64x128, il tronco sta nella cella in basso.
	var ot := Vector2i(3 * TILE, TILE)
	_rett(img, ot, Vector2i(TILE, TILE * 2), Color(0, 0, 0, 0))
	_ellisse(img, Vector2(ot) + Vector2(32, 116), Vector2(24, 8), Color(0.2, 0.25, 0.32, 0.35))
	_rett(img, ot + Vector2i(28, 96), Vector2i(8, 18), Color("5a3d2b"))
	var livelli := [[Vector2(32, 6), 14, 40], [Vector2(32, 26), 20, 64], [Vector2(32, 48), 27, 98]]
	for l in livelli:
		var cima: Vector2 = Vector2(ot) + l[0]
		var mezza: float = l[1]
		var fondo: float = ot.y + l[2]
		_triangolo(img, cima, Vector2(cima.x - mezza - 2, fondo), Vector2(cima.x + mezza + 2, fondo), Color("24402f"))
		_triangolo(img, cima, Vector2(cima.x - mezza, fondo - 2), Vector2(cima.x + mezza, fondo - 2), Color("2f5240"))
		_triangolo(img, cima, Vector2(cima.x - mezza * 0.15, fondo - 3), Vector2(cima.x + mezza, fondo - 3), Color("3d6b52"))
		# Neve sui rami.
		_triangolo(img, cima, Vector2(cima.x - mezza * 0.45, cima.y + (fondo - cima.y) * 0.45), Vector2(cima.x + mezza * 0.45, cima.y + (fondo - cima.y) * 0.45), Color("eef3f8"))
		_ellisse(img, Vector2(cima.x - mezza * 0.6, fondo - 3), Vector2(mezza * 0.35, 2.5), Color("dfe8f1"))
	return img


func _immagine_giocatore() -> Image:
	# Vista dall'alto: mantello di pelliccia, spalle, testa con capelli biondi.
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	_ellisse(img, Vector2(24, 56), Vector2(15, 6), Color(0.15, 0.2, 0.28, 0.4))
	_ellisse(img, Vector2(24, 40), Vector2(15, 16), Color("5b3b28"))     # mantello
	_ellisse(img, Vector2(24, 38), Vector2(13, 14), Color("7a5236"))
	_ellisse(img, Vector2(24, 30), Vector2(14, 7), Color("c9c1b3"))      # collo di pelliccia
	_rett(img, Vector2i(14, 40), Vector2i(20, 4), Color("3c4a5c"))       # cintura
	_ellisse(img, Vector2(24, 20), Vector2(10, 10), Color("e7c08a"))     # viso
	_ellisse(img, Vector2(24, 16), Vector2(10, 7), Color("e3c25f"))      # capelli
	_ellisse(img, Vector2(15, 22), Vector2(3, 6), Color("e3c25f"))
	_ellisse(img, Vector2(33, 22), Vector2(3, 6), Color("e3c25f"))
	img.set_pixel(20, 21, Color("2b2b33"))
	img.set_pixel(28, 21, Color("2b2b33"))
	_contorno(img, Color("1d2430"))
	return img


func _immagine_nemico() -> Image:
	# Predone del gelo: figura incappucciata con occhi azzurri luminosi.
	var img := Image.create(48, 64, false, Image.FORMAT_RGBA8)
	_ellisse(img, Vector2(24, 56), Vector2(15, 6), Color(0.15, 0.2, 0.28, 0.4))
	_triangolo(img, Vector2(24, 8), Vector2(6, 56), Vector2(42, 56), Color("34434d"))
	_triangolo(img, Vector2(24, 10), Vector2(10, 53), Vector2(38, 53), Color("46596545"))
	_ellisse(img, Vector2(24, 50), Vector2(18, 6), Color("2a363f"))
	_ellisse(img, Vector2(24, 22), Vector2(10, 11), Color("2a363f"))     # cappuccio
	_ellisse(img, Vector2(24, 24), Vector2(7, 7), Color("10161b"))       # volto in ombra
	_ellisse(img, Vector2(21, 24), Vector2(1.6, 1.6), Color("8fe8ff"))
	_ellisse(img, Vector2(27, 24), Vector2(1.6, 1.6), Color("8fe8ff"))
	_linea(img, Vector2(36, 30), Vector2(44, 46), Color("aab4bd"))      # lama
	_linea(img, Vector2(37, 30), Vector2(45, 46), Color("d7dee4"))
	_contorno(img, Color("12181d"))
	return img


func _immagine_pulsante(premuto: bool) -> Image:
	var img := Image.create(160, 160, false, Image.FORMAT_RGBA8)
	var c := Vector2(80, 80)
	_ellisse(img, c, Vector2(76, 76), Color(0.85, 0.92, 1.0, 0.85 if premuto else 0.55))
	_ellisse(img, c, Vector2(71, 71), Color(0.12, 0.16, 0.22, 0.75 if premuto else 0.55))
	# Spada stilizzata in diagonale.
	var punta := Vector2(118, 42)
	var elsa := Vector2(62, 98)
	var lama := Color("e8eef5") if premuto else Color("cfd8e2")
	for k in range(-3, 4):
		_linea(img, punta + Vector2(k, -k) * 0.5, elsa + Vector2(k, -k) * 0.5, lama)
	_linea(img, Vector2(50, 84), Vector2(76, 110), Color("c9a24a"))     # guardia
	_linea(img, Vector2(51, 84), Vector2(77, 110), Color("c9a24a"))
	_linea(img, Vector2(52, 83), Vector2(78, 109), Color("c9a24a"))
	for k in range(-2, 3):
		_linea(img, elsa + Vector2(k, 0), Vector2(46, 114) + Vector2(k, 0), Color("6b4a2f"))
	return img


# --- Primitive di disegno -----------------------------------------------------

func _rett(img: Image, pos: Vector2i, size: Vector2i, colore: Color) -> void:
	img.fill_rect(Rect2i(pos, size), colore)


func _miscela(img: Image, x: int, y: int, colore: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, img.get_pixel(x, y).blend(colore))


func _ellisse(img: Image, c: Vector2, r: Vector2, colore: Color) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
			var d := Vector2((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y)
			if d.length_squared() <= 1.0:
				_miscela(img, x, y, colore)


func _triangolo(img: Image, a: Vector2, b: Vector2, c: Vector2, colore: Color) -> void:
	var minimo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var massimo := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	for y in range(floori(minimo.y), ceili(massimo.y) + 1):
		for x in range(floori(minimo.x), ceili(massimo.x) + 1):
			if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), a, b, c):
				_miscela(img, x, y, colore)


func _linea(img: Image, da: Vector2, a: Vector2, colore: Color) -> void:
	var passi := ceili(da.distance_to(a)) + 1
	for i in passi + 1:
		var p := da.lerp(a, float(i) / passi)
		_miscela(img, roundi(p.x), roundi(p.y), colore)


func _contorno(img: Image, colore: Color) -> void:
	# Bordo scuro di 1 px attorno alle parti opache, per staccare lo sprite dalla neve.
	var copia := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if copia.get_pixel(x, y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and copia.get_pixelv(q).a > 0.9:
					img.set_pixel(x, y, colore)
					break


# --- TileSet e livello -----------------------------------------------------------

func _genera_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1) # layer "mondo"
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(TILES_PNG)
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	for c in NEVE + [SENTIERO, CESPUGLIO]:
		src.create_tile(c)
	src.create_tile(ACQUA)
	_collisione(src, ACQUA, Rect2(-32, -32, 64, 64))
	src.create_tile(ROCCIA)
	_collisione(src, ROCCIA, Rect2(-26, -14, 52, 30))
	src.create_tile(ABETE, Vector2i(1, 2))
	var abete := src.get_tile_data(ABETE, 0)
	abete.texture_origin = Vector2i(0, 32) # la parte bassa dell'immagine coincide con la cella
	abete.y_sort_origin = 16
	_collisione(src, ABETE, Rect2(-14, 0, 28, 28))
	var cesp := src.get_tile_data(CESPUGLIO, 0)
	cesp.y_sort_origin = 8
	src.get_tile_data(ROCCIA, 0).y_sort_origin = 12
	ResourceSaver.save(ts, TILESET_PATH)
	print("TileSet salvato in ", TILESET_PATH)


func _collisione(src: TileSetAtlasSource, coord: Vector2i, r: Rect2) -> void:
	var td := src.get_tile_data(coord, 0)
	td.add_collision_polygon(0)
	td.set_collision_polygon_points(0, 0, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))


func _genera_livello() -> void:
	var larghezza: int = MAPPA[0].length()
	for riga: String in MAPPA:
		assert(riga.length() == larghezza, "Tutte le righe della mappa devono avere la stessa lunghezza")
	var ts: TileSet = load(TILESET_PATH)
	var livello := Node2D.new()
	livello.name = "SnowyValley"
	livello.set_script(load("res://scripts/levels/level.gd"))
	var terreno := TileMapLayer.new()
	terreno.name = "Ground"
	terreno.tile_set = ts
	livello.add_child(terreno)
	terreno.owner = livello
	var entita := Node2D.new()
	entita.name = "Entities"
	entita.y_sort_enabled = true
	livello.add_child(entita)
	entita.owner = livello
	var ostacoli := TileMapLayer.new()
	ostacoli.name = "Obstacles"
	ostacoli.tile_set = ts
	ostacoli.y_sort_enabled = true
	entita.add_child(ostacoli)
	ostacoli.owner = livello

	var scena_giocatore: PackedScene = load("res://scenes/player/player.tscn")
	var scena_nemico: PackedScene = load("res://scenes/enemies/frost_raider.tscn")
	var n_nemici := 0
	for y in MAPPA.size():
		for x in larghezza:
			var cella := Vector2i(x, y)
			var simbolo: String = MAPPA[y][x]
			var centro := Vector2(cella * TILE) + Vector2(TILE, TILE) / 2.0
			terreno.set_cell(cella, 0, SENTIERO if simbolo in ["=", "P"] else NEVE[_rng.randi_range(0, 2)])
			match simbolo:
				"~":
					terreno.set_cell(cella, 0, ACQUA)
				"T":
					ostacoli.set_cell(cella, 0, ABETE)
				"R":
					ostacoli.set_cell(cella, 0, ROCCIA)
				"b":
					ostacoli.set_cell(cella, 0, CESPUGLIO)
				"P":
					var g := scena_giocatore.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
					g.position = centro
					entita.add_child(g)
					g.owner = livello
				"E":
					n_nemici += 1
					var e := scena_nemico.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
					e.name = "FrostRaider%d" % n_nemici
					e.position = centro
					entita.add_child(e)
					e.owner = livello
	var scena := PackedScene.new()
	scena.pack(livello)
	DirAccess.make_dir_recursive_absolute("res://scenes/levels")
	ResourceSaver.save(scena, LEVEL_PATH)
	livello.free()
	print("Livello salvato in ", LEVEL_PATH)
