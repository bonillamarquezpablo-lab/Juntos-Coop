extends Node

signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal connected_to_server
signal connection_failed
signal server_disconnected
signal status_changed(message: String)

const PORT: int = 7777
const MAX_REMOTE_PLAYERS: int = 1
const CONNECTION_TIMEOUT_SECONDS: float = 12.0

var _peer: ENetMultiplayerPeer
var _active: bool = false
var _connection_pending: bool = false
var _connection_attempt: int = 0

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func start_host() -> Error:
	shutdown(false)
	_peer = ENetMultiplayerPeer.new()
	var result: Error = _peer.create_server(PORT, MAX_REMOTE_PLAYERS)
	if result != OK:
		_peer = null
		status_changed.emit("No se pudo abrir la partida (error %d)." % result)
		return result
	multiplayer.multiplayer_peer = _peer
	_active = true
	status_changed.emit("Partida local creada. Comparte la IP Wi-Fi y el puerto %d." % PORT)
	return OK

func join_host(ip_address: String) -> Error:
	var clean_ip := ip_address.strip_edges()
	if clean_ip.is_empty() or not IP.is_valid_ip_address(clean_ip):
		status_changed.emit("Introduce una dirección IP válida del anfitrión.")
		return ERR_INVALID_PARAMETER
	shutdown(false)
	_peer = ENetMultiplayerPeer.new()
	var result: Error = _peer.create_client(clean_ip, PORT)
	if result != OK:
		_peer = null
		status_changed.emit("No se pudo iniciar la conexión (error %d)." % result)
		return result
	multiplayer.multiplayer_peer = _peer
	_active = true
	_connection_pending = true
	_connection_attempt += 1
	status_changed.emit("Conectando con %s:%d… Comprueba que ambos móviles usan la misma Wi-Fi." % [clean_ip, PORT])
	_watch_connection_timeout(_connection_attempt)
	return OK

func _watch_connection_timeout(attempt: int) -> void:
	await get_tree().create_timer(CONNECTION_TIMEOUT_SECONDS).timeout
	if attempt != _connection_attempt or not _connection_pending:
		return
	_connection_pending = false
	shutdown(false)
	status_changed.emit("Tiempo de espera agotado. Comprueba la IP, la misma Wi-Fi y que el anfitrión siga dentro.")
	connection_failed.emit()

func shutdown(show_status: bool = true) -> void:
	_connection_attempt += 1
	_connection_pending = false
	if _peer != null:
		_peer.close()
		_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	_active = false
	if show_status:
		status_changed.emit("Desconectado.")

func is_active() -> bool:
	return _active and multiplayer.multiplayer_peer != null

func is_host() -> bool:
	return is_active() and multiplayer.is_server()

func get_local_ipv4_addresses() -> PackedStringArray:
	var addresses := PackedStringArray()
	for address: String in IP.get_local_addresses():
		if address.contains(":"):
			continue
		if address.begins_with("127.") or address.begins_with("169.254."):
			continue
		addresses.append(address)
	return addresses

func _on_peer_connected(peer_id: int) -> void:
	peer_connected.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	peer_disconnected.emit(peer_id)

func _on_connected_to_server() -> void:
	_connection_pending = false
	_connection_attempt += 1
	status_changed.emit("Conectado a la partida.")
	connected_to_server.emit()

func _on_connection_failed() -> void:
	_connection_pending = false
	_active = false
	status_changed.emit("No se pudo conectar. Comprueba la IP y la misma Wi-Fi.")
	connection_failed.emit()

func _on_server_disconnected() -> void:
	_connection_pending = false
	_active = false
	status_changed.emit("Se ha perdido la conexión con el anfitrión.")
	server_disconnected.emit()
