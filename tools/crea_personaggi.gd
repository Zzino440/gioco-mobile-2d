extends SceneTree
## Monta i personaggi del gioco a partire dai pacchetti Quaternius scaricati (vedi CREDITS.md).
##
## Uso, dalla cartella del progetto, dopo `python3 tools/prepara_asset.py <pacchetti>` e `godot --headless --import`:
##   godot --headless -s tools/crea_personaggi.gd -- <cartella con i pacchetti scompattati>
## Con `--solo-animazioni` dopo la cartella rifà solo `animazioni.res` (bastano le due Animation Library).
##
## Per ogni personaggio di `PERSONAGGI` unisce su un solo scheletro i vestiti (Modular Character Outfits),
## la testa (ritagliata dal corpo base: sotto i vestiti il corpo non serve), capelli, barba e le armi in mano,
## con i materiali del gioco. Salva una scena in `assets/models/personaggi/<nome>.scn`.
## Dalle due Universal Animation Library prende le animazioni di `ANIMAZIONI` e le salva in `animazioni.res`:
## tutti i personaggi hanno lo stesso scheletro e le condividono.
## Dopo, lanciare tools/atlante_personaggi.gd: riduce le superfici con una texture unica per vestito.

const USCITA: String = "res://assets/models/personaggi/"
const TEXTURE: String = "res://assets/models/personaggi/texture/"
const OGGETTI: String = "res://assets/models/oggetti/"

## Animazioni da tenere (nomi originali; anteprima su https://quaternius.com/animviewer.html).
const ANIMAZIONI: PackedStringArray = [
	# Universal Animation Library
	"Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Sword_Idle", "Sword_Attack", "Hit_Chest", "Hit_Head",
	"Death01", "Roll", "Interact", "PickUp_Table", "Sitting_Idle_Loop", "Idle_Talking_Loop", "Punch_Cross",
	# Universal Animation Library 2
	"Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_Regular_Combo", "Sword_Heavy_Combo",
	"Sword_Block", "Sword_Dash", "Idle_Shield_Loop", "Shield_OneShot", "Shield_Dash", "Idle_Shield_Break",
	"Hit_Knockback", "LayToIdle", "Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Scratch", "Consume",
	"Chest_Open", "OverhandThrow", "Melee_Hook", "Idle_FoldArms_Loop",
	# Arco (non ci sono animazioni d'arco nei pacchetti: mira e tiro della pistola con l'arco nella sinistra)
	"Pistol_Aim_Neutral", "Pistol_Shoot", "Spell_Simple_Shoot",
	# Ascia a due mani
	"TreeChopping_Loop",
]
## Ossa che contano per ritagliare la testa dal corpo base.
const OSSA_TESTA: PackedStringArray = ["Head", "neck_01"]

## pelle: tinta della pelle; capelli: colore di capelli e barba; occhi: luce propria degli occhi (nero = nessuna);
## vestiti: tinta dei vestiti; senza: pezzi del vestito da togliere; capelli_tipo: file dei capelli ("" = nessuno).
const PERSONAGGI: Dictionary = {
	"guerriero": {
		"vestito": "Male_Ranger", "texture": "T_Ranger_3", "senza": ["Male_Ranger_Head_Hood"],
		"capelli_tipo": "Hair_Long", "barba": true,
		"pelle": Color(1.0, 0.93, 0.88), "capelli": Color(0.62, 0.42, 0.24), "occhi": Color(0, 0, 0), "vestiti": Color(0.95, 0.9, 0.86),
		"destra": "Sword_Bronze", "sinistra": "Shield_Wooden",
	},
	"draugr": {
		"vestito": "Male_Peasant", "texture": "T_Peasant_2", "senza": [],
		"capelli_tipo": "Hair_Long", "barba": true,
		"pelle": Color(0.55, 0.72, 0.82), "capelli": Color(0.85, 0.88, 0.92), "occhi": Color(0.35, 0.85, 1.0), "vestiti": Color(0.8, 0.86, 1.0),
		"destra": "Axe_Bronze", "sinistra": "Shield_Wooden",
	},
	"draugr_minore": {
		"vestito": "Male_Ranger", "texture": "T_Ranger_3", "senza": ["Male_Ranger_Acc_Pauldron", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body_Belt_1", "Male_Ranger_Body_Belt_2"],
		"capelli_tipo": "", "barba": false,
		"pelle": Color(0.55, 0.75, 0.78), "capelli": Color(0.7, 0.75, 0.8), "occhi": Color(0.35, 0.85, 1.0), "vestiti": Color(0.55, 0.62, 0.72),
		"destra": "Sword_Bronze", "sinistra": "",
	},
}
## Come stanno in mano gli oggetti: posizione e rotazione (gradi) rispetto all'osso della mano, scala.
const PRESE: Dictionary = {
	"Sword_Bronze": [Vector3(0.0, 0.09, 0.03), Vector3(90, 0, 0), 1.0],
	"Axe_Bronze": [Vector3(0.0, 0.09, 0.03), Vector3(90, 0, 0), 1.25],
	"Shield_Wooden": [Vector3(0.0, 0.06, 0.0), Vector3(0, 0, 0), 1.15],
}

var _origine: String


func _init() -> void:
	var argomenti: PackedStringArray = OS.get_cmdline_user_args()
	if argomenti.is_empty():
		push_error("Manca la cartella dei pacchetti scaricati.")
		quit(1)
		return
	_origine = argomenti[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(USCITA + "mesh"))
	_crea_animazioni()
	if argomenti.has("--solo-animazioni"):
		quit()
		return
	for nome: String in PERSONAGGI:
		_crea_personaggio(nome, PERSONAGGI[nome])
	quit()


# ---------------------------------------------------------------- lettura dei pacchetti

func _trova(nome_file: String, dentro: String = "") -> String:
	var trovati: PackedStringArray = _cerca(_origine, nome_file)
	for percorso: String in trovati:
		if dentro == "" or percorso.contains(dentro):
			return percorso
	push_error("Non trovo %s nei pacchetti." % nome_file)
	return ""


func _cerca(cartella: String, nome_file: String) -> PackedStringArray:
	var esito: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(cartella):
		if file == nome_file:
			esito.append(cartella.path_join(file))
	for sotto: String in DirAccess.get_directories_at(cartella):
		esito.append_array(_cerca(cartella.path_join(sotto), nome_file))
	return esito


func _carica_gltf(percorso: String) -> Node:
	var documento: GLTFDocument = GLTFDocument.new()
	var stato: GLTFState = GLTFState.new()
	var errore: Error = documento.append_from_file(percorso, stato)
	if errore != OK:
		push_error("Non riesco a leggere %s" % percorso)
		return null
	return documento.generate_scene(stato)


# ---------------------------------------------------------------- animazioni

func _crea_animazioni() -> void:
	var libreria: AnimationLibrary = AnimationLibrary.new()
	for file: String in ["UAL1_Standard.glb", "UAL2_Standard.glb"]:
		var scena: Node = _carica_gltf(_trova(file, "Unreal-Godot"))
		var lettore: AnimationPlayer = scena.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for nome: String in ANIMAZIONI:
			if not lettore.has_animation(nome) or libreria.has_animation(nome):
				continue
			var animazione: Animation = lettore.get_animation(nome).duplicate(true) as Animation
			# Le tracce puntano allo scheletro del pacchetto: le giriamo sul nodo "Scheletro" dei nostri personaggi.
			# Teniamo le rotazioni di tutte le ossa e lo spostamento del solo bacino: il resto è peso inutile.
			for traccia: int in range(animazione.get_track_count() - 1, -1, -1):
				var osso: String = animazione.track_get_path(traccia).get_concatenated_subnames()
				var tipo: Animation.TrackType = animazione.track_get_type(traccia)
				var serve: bool = tipo == Animation.TYPE_ROTATION_3D or (tipo == Animation.TYPE_POSITION_3D and osso == "pelvis")
				if osso.contains("leaf"):
					serve = false
				if not serve:
					animazione.remove_track(traccia)
				else:
					animazione.track_set_path(traccia, NodePath("Scheletro:" + osso))
			animazione.loop_mode = Animation.LOOP_LINEAR if nome.ends_with("_Loop") or nome == "Sword_Idle" else Animation.LOOP_NONE
			libreria.add_animation(nome, animazione)
		scena.free()
	for nome: String in ANIMAZIONI:
		if not libreria.has_animation(nome):
			push_error("Animazione mancante: %s" % nome)
	ResourceSaver.save(libreria, USCITA + "animazioni.res", ResourceSaver.FLAG_COMPRESS)
	print("Animazioni salvate: %d" % libreria.get_animation_list().size())


# ---------------------------------------------------------------- personaggi

func _materiale(colore: String, normale: String, tinta: Color) -> StandardMaterial3D:
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.albedo_texture = load(TEXTURE + colore) as Texture2D
	materiale.albedo_color = tinta
	materiale.roughness = 0.8
	if normale != "":
		materiale.normal_enabled = true
		materiale.normal_texture = load(TEXTURE + normale) as Texture2D
	return materiale


func _crea_personaggio(nome: String, dati: Dictionary) -> void:
	var radice: Node3D = Node3D.new()
	radice.name = nome.to_pascal_case()
	# Lo scheletro è quello del vestito; tutti i pacchetti usano lo stesso.
	var vestito: Node = _carica_gltf(_trova("%s.gltf" % dati["vestito"], "Outfits"))
	var scheletro: Skeleton3D = vestito.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var posa: Transform3D = (scheletro.get_parent() as Node3D).transform * scheletro.transform
	scheletro.get_parent().remove_child(scheletro)
	scheletro.name = "Scheletro"
	scheletro.transform = posa
	radice.add_child(scheletro)
	scheletro.owner = radice
	var prefisso: String = dati["texture"]
	var materiali: Dictionary = {
		"vestito": _materiale(prefisso + "_BaseColor.png", prefisso.trim_suffix("_2").trim_suffix("_3") + "_Normal.png", dati["vestiti"]),
		"mani": _materiale("T_Regular_Male_Dark_BaseColor.png", "", dati["pelle"]),
		"testa": _materiale("T_Superhero_Male_Dark.png", "", dati["pelle"]),
		"capelli": _materiale("T_Hair_1_BaseColor.png", "", dati["capelli"]),
		"occhi": _materiale("T_Eye_Brown.png", "", Color.WHITE),
	}
	(materiali["testa"] as StandardMaterial3D).roughness = 0.7
	(materiali["capelli"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var luce_occhi: Color = dati["occhi"]
	if luce_occhi != Color(0, 0, 0):
		var occhi: StandardMaterial3D = materiali["occhi"]
		occhi.emission_enabled = true
		occhi.emission = luce_occhi
		occhi.emission_energy_multiplier = 3.0
		occhi.albedo_color = luce_occhi
	var senza: Array = dati["senza"]
	for parte: Node in scheletro.find_children("*", "MeshInstance3D", true, false):
		if senza.has(String(parte.name)):
			parte.get_parent().remove_child(parte)
			parte.free()
	# Testa, sopracciglia, occhi dal corpo base; poi capelli e barba.
	var da_unire: Array[String] = [_trova("Superhero_Male_FullBody.gltf", "Godot")]
	if dati["capelli_tipo"] != "":
		da_unire.append(_trova("%s.gltf" % dati["capelli_tipo"], "Rigged"))
	if dati["barba"]:
		da_unire.append(_trova("Hair_Beard.gltf", "Rigged"))
	for percorso: String in da_unire:
		var scena: Node = _carica_gltf(percorso)
		for parte: Node in scena.find_children("*", "MeshInstance3D", true, false):
			parte.get_parent().remove_child(parte)
			scheletro.add_child(parte)
		scena.free()
	# Tutti i pezzi diventano una sola mesh con una superficie per materiale: su telefono ogni superficie
	# è una chiamata di disegno (due con le ombre), e un personaggio a pezzi ne costava quasi venti.
	var gruppi: Dictionary = {}
	var pose: Dictionary = {}
	for parte: Node in scheletro.find_children("*", "MeshInstance3D", true, false):
		var pezzo: MeshInstance3D = parte as MeshInstance3D
		if not pezzo.transform.is_equal_approx(Transform3D.IDENTITY):
			push_warning("%s: il pezzo %s non è nell'origine" % [nome, pezzo.name])
		_raccogli_pezzo(pezzo, scheletro, gruppi, pose)
		pezzo.get_parent().remove_child(pezzo)
		pezzo.free()
	var pelle: Skin = Skin.new()
	for osso: int in scheletro.get_bone_count():
		var posa_osso: Transform3D = pose[osso] if pose.has(osso) else scheletro.get_bone_global_rest(osso).affine_inverse()
		pelle.add_bind(osso, posa_osso)
	var costruttore: ImporterMesh = ImporterMesh.new()
	for quale: String in ["vestito", "mani", "testa", "capelli", "occhi"]:
		if not gruppi.has(quale):
			continue
		costruttore.add_surface(Mesh.PRIMITIVE_TRIANGLES, _unisci(gruppi[quale]), [], {}, materiali[quale], quale)
	# Versioni alleggerite per quando il personaggio è piccolo sullo schermo (le sceglie Godot da solo).
	costruttore.generate_lods(25.0, 60.0, [])
	var mesh: ArrayMesh = costruttore.get_mesh()
	var triangoli: int = 0
	for superficie: int in mesh.get_surface_count():
		triangoli += mesh.surface_get_array_index_len(superficie) / 3
	var percorso_mesh: String = "%smesh/%s.res" % [USCITA, nome]
	ResourceSaver.save(mesh, percorso_mesh, ResourceSaver.FLAG_COMPRESS)
	var percorso_pelle: String = "%smesh/pelle.res" % USCITA
	if not ResourceLoader.exists(percorso_pelle):
		ResourceSaver.save(pelle, percorso_pelle, ResourceSaver.FLAG_COMPRESS)
	var corpo: MeshInstance3D = MeshInstance3D.new()
	corpo.name = "Corpo"
	scheletro.add_child(corpo)
	corpo.owner = radice
	corpo.skeleton = NodePath("..")
	corpo.mesh = load(percorso_mesh) as ArrayMesh
	corpo.skin = load(percorso_pelle) as Skin
	var superfici: int = mesh.get_surface_count()
	vestito.free()
	# Armi in mano.
	for lato: Array in [["destra", "hand_r", "ManoDestra"], ["sinistra", "hand_l", "ManoSinistra"]]:
		var oggetto: String = dati[lato[0]]
		if oggetto == "":
			continue
		var aggancio: BoneAttachment3D = BoneAttachment3D.new()
		aggancio.name = lato[2]
		aggancio.bone_name = lato[1]
		scheletro.add_child(aggancio)
		aggancio.owner = radice
		var arma: Node3D = (load(OGGETTI + oggetto + ".gltf") as PackedScene).instantiate() as Node3D
		arma.name = oggetto
		var presa: Array = PRESE[oggetto]
		var giro: Vector3 = presa[1]
		arma.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(giro.x), deg_to_rad(giro.y), deg_to_rad(giro.z))).scaled(Vector3.ONE * float(presa[2])), presa[0])
		aggancio.add_child(arma)
		arma.owner = radice
	# Lettore delle animazioni, con la libreria condivisa.
	var lettore: AnimationPlayer = AnimationPlayer.new()
	lettore.name = "Animazioni"
	radice.add_child(lettore)
	lettore.owner = radice
	lettore.add_animation_library(&"", load(USCITA + "animazioni.res") as AnimationLibrary)
	var scena_finale: PackedScene = PackedScene.new()
	scena_finale.pack(radice)
	ResourceSaver.save(scena_finale, "%s%s.scn" % [USCITA, nome], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangoli, %d superfici" % [nome, triangoli, superfici])
	radice.free()


## Aggiunge a `gruppi` le superfici di un pezzo, divise per materiale del gioco; del corpo base tiene solo
## testa e collo. Le ossa sono rinumerate con gli indici dello scheletro (ogni pezzo aveva la sua pelle) e
## portate a 4 pesi per vertice. In `pose` finisce la posa di legame di ogni osso incontrato.
func _raccogli_pezzo(pezzo: MeshInstance3D, scheletro: Skeleton3D, gruppi: Dictionary, pose: Dictionary) -> void:
	var vecchia: Mesh = pezzo.mesh
	var pelle: Skin = pezzo.skin
	var osso_di: PackedInt32Array = PackedInt32Array()
	var correzioni: Array[Transform3D] = []
	var da_correggere: bool = false
	for legame: int in pelle.get_bind_count():
		var nome_osso: String = String(pelle.get_bind_name(legame))
		var osso: int = scheletro.find_bone(nome_osso) if nome_osso != "" else pelle.get_bind_bone(legame)
		osso_di.append(osso)
		if not pose.has(osso):
			pose[osso] = pelle.get_bind_pose(legame)
		# Testa e capelli sono legati a una posa di riposo un po' diversa da quella dei vestiti:
		# la correzione li riporta sulla posa comune, così tutti i pezzi possono usare la stessa pelle.
		var correzione: Transform3D = (pose[osso] as Transform3D).affine_inverse() * pelle.get_bind_pose(legame)
		correzioni.append(correzione)
		if not correzione.is_equal_approx(Transform3D.IDENTITY):
			da_correggere = true
	for superficie: int in vecchia.get_surface_count():
		var nome_materiale: String = vecchia.surface_get_material(superficie).resource_name
		var dati: Array = vecchia.surface_get_arrays(superficie)
		var quale: String = "vestito"
		if nome_materiale.contains("Regular"):
			quale = "mani"
		elif nome_materiale.contains("Superhero"):
			quale = "testa"
			dati = _solo_testa(dati, pelle, scheletro)
		elif nome_materiale.contains("Hair"):
			quale = "capelli"
		elif nome_materiale.contains("Eye"):
			quale = "occhi"
		var vertici: int = (dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var ossa: PackedInt32Array = dati[Mesh.ARRAY_BONES]
		var pesi: PackedFloat32Array = dati[Mesh.ARRAY_WEIGHTS]
		var per_vertice: int = ossa.size() / vertici
		if da_correggere:
			var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
			var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
			var ha_tangenti: bool = dati[Mesh.ARRAY_TANGENT] != null
			var tangenti: PackedFloat32Array = dati[Mesh.ARRAY_TANGENT] if ha_tangenti else PackedFloat32Array()
			for v: int in vertici:
				var punto: Vector3 = Vector3.ZERO
				var normale: Vector3 = Vector3.ZERO
				var tangente: Vector3 = Vector3.ZERO
				var totale: float = 0.0
				for k: int in per_vertice:
					var peso: float = pesi[v * per_vertice + k]
					if peso <= 0.0:
						continue
					var correzione: Transform3D = correzioni[ossa[v * per_vertice + k]]
					punto += peso * (correzione * punti[v])
					normale += peso * (correzione.basis * normali[v])
					if ha_tangenti:
						tangente += peso * (correzione.basis * Vector3(tangenti[v * 4], tangenti[v * 4 + 1], tangenti[v * 4 + 2]))
					totale += peso
				if totale <= 0.0:
					continue
				punti[v] = punto / totale
				normali[v] = normale.normalized()
				if ha_tangenti:
					tangente = tangente.normalized()
					tangenti[v * 4] = tangente.x
					tangenti[v * 4 + 1] = tangente.y
					tangenti[v * 4 + 2] = tangente.z
			dati[Mesh.ARRAY_VERTEX] = punti
			dati[Mesh.ARRAY_NORMAL] = normali
			if ha_tangenti:
				dati[Mesh.ARRAY_TANGENT] = tangenti
		var nuove_ossa: PackedInt32Array = PackedInt32Array()
		var nuovi_pesi: PackedFloat32Array = PackedFloat32Array()
		nuove_ossa.resize(vertici * 4)
		nuovi_pesi.resize(vertici * 4)
		for v: int in vertici:
			# I 4 pesi più grandi, riportati a somma 1.
			var coppie: Array = []
			for k: int in per_vertice:
				coppie.append([pesi[v * per_vertice + k], osso_di[ossa[v * per_vertice + k]]])
			coppie.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			var somma: float = 0.0
			for k: int in 4:
				somma += float(coppie[k][0])
			for k: int in 4:
				var peso: float = float(coppie[k][0]) / somma if somma > 0.0 else 0.0
				nuovi_pesi[v * 4 + k] = peso
				nuove_ossa[v * 4 + k] = int(coppie[k][1]) if peso > 0.0 else 0
		dati[Mesh.ARRAY_BONES] = nuove_ossa
		dati[Mesh.ARRAY_WEIGHTS] = nuovi_pesi
		if not gruppi.has(quale):
			gruppi[quale] = []
		(gruppi[quale] as Array).append(dati)


## Unisce più superfici in una sola. Colori dei vertici e secondi UV servono solo agli shader del
## pacchetto e non vengono copiati.
func _unisci(pezzi: Array) -> Array:
	var vertici: PackedVector3Array = PackedVector3Array()
	var normali: PackedVector3Array = PackedVector3Array()
	var tangenti: PackedFloat32Array = PackedFloat32Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var ossa: PackedInt32Array = PackedInt32Array()
	var pesi: PackedFloat32Array = PackedFloat32Array()
	var indici: PackedInt32Array = PackedInt32Array()
	for dati: Array in pezzi:
		var base: int = vertici.size()
		var quanti: int = (dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		vertici.append_array(dati[Mesh.ARRAY_VERTEX])
		normali.append_array(dati[Mesh.ARRAY_NORMAL])
		uv.append_array(dati[Mesh.ARRAY_TEX_UV])
		if dati[Mesh.ARRAY_TANGENT] != null:
			tangenti.append_array(dati[Mesh.ARRAY_TANGENT])
		else:
			for v: int in quanti:
				tangenti.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 1.0]))
		ossa.append_array(dati[Mesh.ARRAY_BONES])
		pesi.append_array(dati[Mesh.ARRAY_WEIGHTS])
		for indice: int in dati[Mesh.ARRAY_INDEX] as PackedInt32Array:
			indici.append(base + indice)
	var esito: Array = []
	esito.resize(Mesh.ARRAY_MAX)
	esito[Mesh.ARRAY_VERTEX] = vertici
	esito[Mesh.ARRAY_NORMAL] = normali
	esito[Mesh.ARRAY_TANGENT] = tangenti
	esito[Mesh.ARRAY_TEX_UV] = uv
	esito[Mesh.ARRAY_BONES] = ossa
	esito[Mesh.ARRAY_WEIGHTS] = pesi
	esito[Mesh.ARRAY_INDEX] = indici
	return esito


func _solo_testa(dati: Array, pelle: Skin, scheletro: Skeleton3D) -> Array:
	var vertici: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var ossa: PackedInt32Array = dati[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = dati[Mesh.ARRAY_WEIGHTS]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var per_vertice: int = ossa.size() / vertici.size()
	# Quali legami della pelle corrispondono a testa e collo.
	var legami_testa: Dictionary = {}
	for legame: int in pelle.get_bind_count():
		var nome_osso: String = String(pelle.get_bind_name(legame))
		if nome_osso == "":
			nome_osso = scheletro.get_bone_name(pelle.get_bind_bone(legame))
		if OSSA_TESTA.has(nome_osso):
			legami_testa[legame] = true
	var tieni: PackedByteArray = PackedByteArray()
	tieni.resize(vertici.size())
	for v: int in vertici.size():
		var somma: float = 0.0
		for k: int in per_vertice:
			if legami_testa.has(ossa[v * per_vertice + k]):
				somma += pesi[v * per_vertice + k]
		tieni[v] = 1 if somma >= 0.3 else 0
	# Tiene i triangoli che hanno almeno un vertice della testa e rinumera i vertici usati.
	var nuovo_indice: PackedInt32Array = PackedInt32Array()
	nuovo_indice.resize(vertici.size())
	nuovo_indice.fill(-1)
	var usati: PackedInt32Array = PackedInt32Array()
	var nuovi_indici: PackedInt32Array = PackedInt32Array()
	for t: int in range(0, indici.size(), 3):
		if tieni[indici[t]] + tieni[indici[t + 1]] + tieni[indici[t + 2]] == 0:
			continue
		for k: int in 3:
			var v: int = indici[t + k]
			if nuovo_indice[v] < 0:
				nuovo_indice[v] = usati.size()
				usati.append(v)
			nuovi_indici.append(nuovo_indice[v])
	var esito: Array = []
	esito.resize(Mesh.ARRAY_MAX)
	for canale: int in Mesh.ARRAY_MAX:
		var colonna: Variant = dati[canale]
		if colonna == null or canale == Mesh.ARRAY_INDEX:
			continue
		var passo: int = 1
		if canale == Mesh.ARRAY_TANGENT:
			passo = 4
		elif canale == Mesh.ARRAY_BONES or canale == Mesh.ARRAY_WEIGHTS:
			passo = per_vertice
		var nuova: Variant = colonna.duplicate()
		nuova.resize(usati.size() * passo)
		for i: int in usati.size():
			for k: int in passo:
				nuova[i * passo + k] = colonna[usati[i] * passo + k]
		esito[canale] = nuova
	esito[Mesh.ARRAY_INDEX] = nuovi_indici
	return esito
