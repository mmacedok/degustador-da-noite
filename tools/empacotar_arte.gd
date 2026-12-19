extends SceneTree
## Empacota os assets de arte usados em runtime (que ficam atrás de arte/.gdignore) em arte.pck.

const RAIZES := [
	"arte/fontes",
	"arte/sprites/claude",
	"arte/sprites/civis",
	"arte/sprites/degustador",
	"arte/cenario/discord/pisos",
	"arte/cenario/discord/paredes",
	"arte/cenario/discord/objetos",
	"arte/cenario/discord/andar1/pisos",
	"arte/cenario/discord/andar1/paredes",
	"arte/cenario/discord/andar1/objetos",
	"arte/cenario/discord/andar2/pisos",
	"arte/cenario/discord/andar2/paredes",
	"arte/cenario/discord/andar2/objetos",
	"arte/cenario/discord/andar3/pisos",
	"arte/cenario/discord/andar3/paredes",
	"arte/cenario/discord/andar3/objetos",
	"arte/cenario/discord/andar4/pisos",
	"arte/cenario/discord/andar4/paredes",
	"arte/cenario/discord/andar4/objetos",
	"arte/cenario/discord/andar5/pisos",
	"arte/cenario/discord/andar5/paredes",
	"arte/cenario/discord/andar5/objetos",
]

var _total := 0


func _init() -> void:
	var saida := "releases/alpha-0.1/arte.pck"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.substr(8)
	var pck := PCKPacker.new()
	var err := pck.pck_start(saida)
	if err != OK:
		push_error("Falha ao criar " + saida + ": " + str(err))
		quit(1)
		return
	var base := ProjectSettings.globalize_path("res://")
	for rel in RAIZES:
		_adicionar_pasta(pck, base.path_join(rel), "res://" + rel)
	err = pck.flush()
	if err != OK:
		push_error("Falha ao gravar " + saida + ": " + str(err))
		quit(1)
		return
	print("arte.pck criado com %d arquivos em %s" % [_total, saida])
	quit(0)


func _adicionar_pasta(pck: PCKPacker, abs_dir: String, res_dir: String) -> void:
	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome := dir.get_next()
	while nome != "":
		if not nome.begins_with("."):
			var abs_item := abs_dir.path_join(nome)
			var res_item := res_dir + "/" + nome
			if dir.current_is_dir():
				_adicionar_pasta(pck, abs_item, res_item)
			elif nome.ends_with(".png") or nome.ends_with(".json") or nome.ends_with(".ttf"):
				pck.add_file(res_item, abs_item)
				_total += 1
		nome = dir.get_next()
	dir.list_dir_end()
