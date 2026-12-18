extends Node
## Conexão do coop: o Worker degustador-salas dá o código da sala e repassa a conversa inicial; depois
## os dois jogadores ficam ligados direto por WebRTC (extensão webrtc-native em addons/).

signal mudou  # estado ou erro novo, para a tela de coop
signal caiu   # a conexão acabou no meio da sala

const SERVIDOR := "wss://degustador-salas.mmacedohenrik.workers.dev"
## Tempo para os dois se acharem depois que o amigo entra na sala.
const PRAZO_CONEXAO := 25.0
const ERROS := {
	"codigo": "CÓDIGO ERRADO",
	"cheia": "SALA CHEIA",
	"saiu": "O AMIGO SAIU",
	"servidor": "SEM INTERNET OU SERVIDOR FORA DO AR",
	"conexao": "NÃO DEU PARA CONECTAR. TENTE DE NOVO",
	"webrtc": "ESTE JOGO VEIO SEM A PARTE DE REDE (WEBRTC)",
}

var papel := ""       # anfitriao, convidado
var estado := ""      # "", sinal, esperando, conectando, pronto
var erro := ""
var codigo := ""
var jogo
var _ws := WebSocketPeer.new()
var _ws_aberto := false
var _rtc: WebRTCPeerConnection
var _mp: WebRTCMultiplayerPeer
var _ice: Array = []
var _prazo := 0.0


func _ready() -> void:
	jogo = get_parent()
	multiplayer.peer_connected.connect(_par_conectou)
	multiplayer.peer_disconnected.connect(_par_saiu)


func pronto() -> bool:
	return estado == "pronto"


func criar() -> void:
	_abrir("anfitriao", SERVIDOR + "/criar")


func entrar(cod: String) -> void:
	cod = cod.strip_edges().to_upper()
	var limpo := ""
	for ch in cod:
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			limpo += ch
	if limpo.length() != 5:
		_falhar("codigo")
		return
	codigo = limpo
	_abrir("convidado", SERVIDOR + "/entrar/" + limpo)


func sair() -> void:
	if _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	_ws_aberto = false
	if _mp != null:
		multiplayer.multiplayer_peer = null
		_mp.close()
	_mp = null
	_rtc = null
	papel = ""
	estado = ""
	codigo = ""


func _abrir(p: String, url: String) -> void:
	sair()
	erro = ""
	papel = p
	if not ClassDB.class_exists("WebRTCPeerConnection") or WebRTCPeerConnection.new().initialize({}) != OK:
		_falhar("webrtc")
		return
	estado = "sinal"
	_ws = WebSocketPeer.new()
	if _ws.connect_to_url(url) != OK:
		_falhar("servidor")
		return
	_prazo = 12.0
	mudou.emit()


func _falhar(qual: String) -> void:
	sair()
	erro = ERROS.get(qual, qual)
	mudou.emit()


func _process(dt: float) -> void:
	if estado == "" or estado == "pronto":
		return
	_prazo -= dt
	if _prazo <= 0.0:
		_falhar("servidor" if estado == "sinal" else "conexao")
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		_ws_aberto = true
		while _ws.get_available_packet_count() > 0:
			var msg = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
			if msg is Dictionary:
				_sinal(msg)
				if estado == "":
					return
	elif st == WebSocketPeer.STATE_CLOSED:
		# depois de conectado o Worker já não importa; antes disso, fechar é erro
		if estado != "conectando" or not _ws_aberto:
			_falhar("servidor" if not _ws_aberto else "conexao")


func _sinal(msg: Dictionary) -> void:
	match msg.get("tipo", ""):
		"codigo":
			codigo = msg["codigo"]
			_ice = msg.get("ice", [])
			estado = "esperando"
			_prazo = 30.0 * 60.0
			mudou.emit()
		"sala":
			_ice = msg.get("ice", [])
			_comecar_rtc(2, 1)
		"entrou":
			_comecar_rtc(1, 2)
			_rtc.create_offer()
		"saiu":
			# o convidado desistiu antes de conectar: a sala continua esperando outro
			if _mp != null:
				multiplayer.multiplayer_peer = null
				_mp.close()
			_mp = null
			_rtc = null
			estado = "esperando"
			_prazo = 30.0 * 60.0
			mudou.emit()
		"erro":
			_falhar(msg.get("erro", "conexao"))
		"sdp":
			_rtc.set_remote_description(msg["t"], msg["sdp"])
		"ice":
			_rtc.add_ice_candidate(msg["m"], int(msg["i"]), msg["n"])


func _comecar_rtc(meu_id: int, outro_id: int) -> void:
	estado = "conectando"
	_prazo = PRAZO_CONEXAO
	_mp = WebRTCMultiplayerPeer.new()
	if meu_id == 1:
		_mp.create_server()
	else:
		_mp.create_client(meu_id)
	_rtc = WebRTCPeerConnection.new()
	_rtc.initialize({"iceServers": _ice})
	_rtc.session_description_created.connect(func(t: String, sdp: String) -> void:
		_rtc.set_local_description(t, sdp)
		_mandar_sinal({"tipo": "sdp", "t": t, "sdp": sdp}))
	_rtc.ice_candidate_created.connect(func(m: String, i: int, n: String) -> void:
		_mandar_sinal({"tipo": "ice", "m": m, "i": i, "n": n}))
	_mp.add_peer(_rtc, outro_id)
	multiplayer.multiplayer_peer = _mp
	mudou.emit()


func _mandar_sinal(msg: Dictionary) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(msg))


func _par_conectou(_id: int) -> void:
	estado = "pronto"
	_ws.close()
	jogo.coop.reiniciar_sessao()
	jogo.rede_papel = papel
	jogo.eu = 0 if papel == "anfitriao" else 1
	if papel == "anfitriao":
		jogo.escolhidos = [jogo.escolhidos[0], jogo.escolhidos[0]]
		jogo.carregar_andar(0)
		jogo.tela = "titulo"
	mudou.emit()


func _par_saiu(_id: int) -> void:
	if estado != "pronto":
		return
	jogo.sair_do_coop()
	erro = ERROS["saiu"]
	caiu.emit()
	mudou.emit()


# ---------------------------------------------------------------- mensagens da partida

func mandar_retrato(r: Dictionary) -> void:
	_retrato.rpc(r)


func mandar_efeitos(pacote: Array) -> void:
	_efeitos.rpc(pacote)


func mandar_entrada(e: Dictionary) -> void:
	_entrada.rpc_id(1, e)


func mandar_aviso(a: Dictionary) -> void:
	_aviso.rpc(a)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _retrato(r: Dictionary) -> void:
	jogo.coop.aplicar_retrato(r)


@rpc("authority", "call_remote", "reliable", 2)
func _efeitos(pacote: Array) -> void:
	jogo.coop.receber_efeitos(pacote)


@rpc("any_peer", "call_remote", "unreliable_ordered", 3)
func _entrada(e: Dictionary) -> void:
	jogo.coop.receber_entrada(e)


## Escolha de personagem e início da partida, na sala.
@rpc("any_peer", "call_remote", "reliable", 4)
func _aviso(a: Dictionary) -> void:
	jogo.menu_coop.aviso(a)
