extends SceneTree
## Alleggerisce le scene dei personaggi in assets/models/personaggi/: unisce i pezzi animati (corpo,
## vestiti, capelli, occhi) in una mesh con una superficie per materiale e aggiunge i livelli di dettaglio.
## Da 13-15 draw call a personaggio si passa a 4-5 (il doppio con le ombre).
##
## Uso, dopo tools/crea_personaggi.gd (o da solo sulle scene già fatte):
##   godot --headless -s tools/ottimizza_personaggi.gd
## Le vecchie mesh dei pezzi in personaggi/mesh/ non usate da nessuna scena vengono cancellate.

const CARTELLA: String = "res://assets/models/personaggi/"
const UNISCI: Script = preload("res://scripts/components/unisci_mesh.gd")


func _init() -> void:
	var usate: Dictionary = {}
	for file: String in DirAccess.get_files_at(CARTELLA):
		if not file.ends_with(".scn"):
			continue
		var nome: String = file.get_basename()
		var radice: Node = (load(CARTELLA + file) as PackedScene).instantiate()
		var scheletri: Array[Node] = radice.find_children("*", "Skeleton3D", true, false)
		if scheletri.is_empty():
			radice.free()
			continue
		var percorso_mesh: String = "%smesh/%s_corpo.res" % [CARTELLA, nome]
		var triangoli: int = UNISCI.unisci_in_scena(scheletri[0] as Skeleton3D, percorso_mesh)
		if triangoli > 0:
			var scena: PackedScene = PackedScene.new()
			scena.pack(radice)
			ResourceSaver.save(scena, CARTELLA + file, ResourceSaver.FLAG_COMPRESS)
			print("%s: pezzi uniti, %d triangoli" % [nome, triangoli])
		for mesh: Node in radice.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mesh as MeshInstance3D).mesh
			if m != null and m.resource_path != "":
				usate[m.resource_path] = true
		radice.free()
	for file: String in DirAccess.get_files_at(CARTELLA + "mesh"):
		var percorso: String = CARTELLA + "mesh/" + file
		if file.ends_with(".res") and not usate.has(percorso):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(percorso))
			print("tolta mesh non più usata: ", file)
	quit()
