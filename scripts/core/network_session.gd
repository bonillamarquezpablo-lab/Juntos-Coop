extends Node

signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal connected_to_server
signal connection_failed
signal server_disconnected
signal status_changed(message: String)

const LAN_PORT: int = 7777
const ONLINE_PORT: int = 7778
const MAX_PLAYERS: int = 2
const CONNECTION_TIMEOUT_SECONDS: float = 15.0
const MIN_ROOM_CODE_LENGTH: int = 6
const MAX_ROOM_CODE_LENGTH: int = 32

var _peer: MultiplayerPeer
var _mode: StringName = &""
var _active: bool = false
var _connection_pending: bool = false
var _connection_attempt: int = 0
var _pending_room_code: String = ""
var _server_room_code: String = ""
var _authenticated_peers: Dictionary = {}
var _pending_auth_peers: Dictionary = {}
var _closing_peer: WebSocketMultiplayerPeer
var _intentional_shutdown: bool = false

func _ready() -> void:
	if multiplayer.multiplayer_peer == null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func start_host() -> Error:
	shutdown(false)
	var peer := ENetMultiplayerPeer.new()
	var result: Error = peer.create_server(LAN_PORT, 1)
	if result != OK:
		status_changed.emit("No se pudo abrir la partida local (error %d)." % result)
		return result
	_peer = peer
	multiplayer.multiplayer_peer = _peer
	_mode = &"lan_host"
	_active = true
	status_changed.emit("Partida local creada. Comparte la IP Wi-Fi y el puerto %d." % LAN_PORT)
	return OK

func _is_valid_ipv4_address(value: String) -> bool:
	var parts := value.split(".", true)
	if parts.size() != 4:
		return false
	for part: String in parts:
		if part.is_empty() or part.length() > 3 or not part.is_valid_int():
			return false
		var octet := int(part)
		if octet < 0 or octet > 255:
			return false
	return true

func join_host(ip_address: String) -> Error:
	var clean_ip := ip_address.strip_edges()
	if not _is_valid_ipv4_address(clean_ip):
		status_changed.emit("Introduce una dirección IP válida del anfitrión.")
		return ERR_INVALID_PARAMETER
	shutdown(false)
	var peer := ENetMultiplayerPeer.new()
	var result: Error = peer.create_client(clean_ip, LAN_PORT)
	if result != OK:
		status_changed.emit("No se pudo iniciar la conexión local (error %d)." % result)
		return result
	_peer = peer
	multiplayer.multiplayer_peer = _peer
	_mode = &"lan_client"
	_active = true
	_connection_pending = true
	_connection_attempt += 1
	status_changed.emit("Conectando con %s:%d… Comprueba que ambos móviles usan la misma Wi-Fi." % [clean_ip, LAN_PORT])
	_watch_connection_timeout(_connection_attempt)
	return OK

func join_online(server_url: String, room_code: String) -> Error:
	var clean_url := server_url.strip_edges()
	var clean_code := room_code.strip_edges()
	if not (clean_url.begins_with("wss://") or clean_url.begins_with("ws://")):
		status_changed.emit("La dirección online debe empezar por wss://.")
		return ERR_INVALID_PARAMETER
	if clean_url.begins_with("ws://") and not (clean_url.contains("localhost") or clean_url.contains("127.0.0.1")):
		status_changed.emit("Para jugar por Internet se exige una conexión segura wss://.")
		return ERR_INVALID_PARAMETER
	if clean_code.length() < MIN_ROOM_CODE_LENGTH or clean_code.length() > MAX_ROOM_CODE_LENGTH:
		status_changed.emit("El código privado debe tener entre 6 y 32 caracteres.")
		return ERR_INVALID_PARAMETER

	shutdown(false)
	var peer := WebSocketMultiplayerPeer.new()
	peer.handshake_timeout = 8.0
	peer.inbound_buffer_size = 131072
	peer.outbound_buffer_size = 131072
	peer.max_queued_packets = 64
	var result: Error = peer.create_client(clean_url)
	if result != OK:
		status_changed.emit("No se pudo iniciar la conexión online (error %d)." % result)
		return result

	_peer = peer
	multiplayer.multiplayer_peer = _peer
	_mode = &"online_client"
	_active = true
	_connection_pending = true
	_pending_room_code = clean_code
	_connection_attempt += 1
	status_changed.emit("Conectando con el servidor seguro…")
	_watch_connection_timeout(_connection_attempt)
	return OK

func start_online_server(port: int = ONLINE_PORT, bind_address: String = "0.0.0.0") -> Error:
	shutdown(false)
	var secret := OS.get_environment("JUNTOS_ROOM_CODE").strip_edges()
	if secret.length() < MIN_ROOM_CODE_LENGTH or secret.length() > MAX_ROOM_CODE_LENGTH:
		push_error("JUNTOS_SERVER: define JUNTOS_ROOM_CODE con entre 6 y 32 caracteres.")
		return ERR_INVALID_PARAMETER
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = 131072
	peer.outbound_buffer_size = 131072
	peer.max_queued_packets = 64
	var result: Error = peer.create_server(port, bind_address)
	if result != OK:
		push_error("JUNTOS_SERVER: no se pudo abrir WebSocket en %s:%d (error %d)." % [bind_address, port, result])
		return result
	_peer = peer
	multiplayer.multiplayer_peer = _peer
	_mode = &"online_server"
	_server_room_code = secret
	_authenticated_peers.clear()
	_pending_auth_peers.clear()
	_active = true
	print("JUNTOS_SERVER: WebSocket escuchando en %s:%d; máximo 2 jugadores." % [bind_address, port])
	return OK

func is_dedicated_server_requested() -> bool:
	return OS.get_cmdline_user_args().has("--juntos-server")

func get_server_port_from_environment() -> int:
	var value := OS.get_environment("JUNTOS_PORT")
	if value.is_valid_int():
		return clampi(int(value), 1024, 65535)
	return ONLINE_PORT

func get_server_bind_address_from_environment() -> String:
	var value := OS.get_environment("JUNTOS_BIND_ADDRESS").strip_edges()
	return value if not value.is_empty() else "0.0.0.0"

func is_online_server() -> bool:
	return _mode == &"online_server" and is_active()

func is_online_client() -> bool:
	return _mode == &"online_client"

func can_send_to_peer(peer_id: int) -> bool:
	if not is_active() or not multiplayer.is_server() or not multiplayer.get_peers().has(peer_id):
		return false
	if _peer is WebSocketMultiplayerPeer:
		var websocket_peer := (_peer as WebSocketMultiplayerPeer).get_peer(peer_id)
		return websocket_peer != null and websocket_peer.get_ready_state() == WebSocketPeer.STATE_OPEN
	return true

func is_lan_client() -> bool:
	return _mode == &"lan_client"

func promote_lan_client_to_host() -> Error:
	if _mode != &"lan_client":
		return ERR_UNAVAILABLE
	# The previous host is gone. Keep this device's world and let it become
	# the new LAN authority so the other player can rejoin using the new IP.
	return start_host()

func is_active() -> bool:
	return _active and multiplayer.multiplayer_peer != null

func is_host() -> bool:
	return _mode == &"lan_host" and is_active() and multiplayer.is_server()

func get_local_ipv4_addresses() -> PackedStringArray:
	var addresses := PackedStringArray()
	for address: String in IP.get_local_addresses():
		if address.contains(":"):
			continue
		if address.begins_with("127.") or address.begins_with("169.254."):
			continue
		addresses.append(address)
	return addresses

func _reset_session_state() -> void:
	_connection_attempt += 1
	_connection_pending = false
	_pending_room_code = ""
	_authenticated_peers.clear()
	_pending_auth_peers.clear()
	_server_room_code = ""
	_peer = null
	_mode = &""
	_active = false

func shutdown(show_status: bool = true) -> void:
	# Session replacement remains synchronous for host/join entry points.
	# Graceful close is an explicit opt-in via shutdown_gracefully().
	if _closing_peer != null:
		if multiplayer.multiplayer_peer == _closing_peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_closing_peer.close()
		_closing_peer = null
		_intentional_shutdown = false

	var previous_peer := _peer
	_reset_session_state()
	if previous_peer != null:
		# Detach before close so MultiplayerAPI cannot keep sending on a closing peer.
		if multiplayer.multiplayer_peer == previous_peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		previous_peer.close()
	elif not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

	if show_status:
		status_changed.emit("Desconectado.")

func shutdown_gracefully(show_status: bool = true) -> void:
	if _closing_peer != null:
		if multiplayer.multiplayer_peer == _closing_peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_closing_peer.close()
		_closing_peer = null
		_intentional_shutdown = false

	var previous_peer := _peer
	var previous_mode := _mode
	var previous_websocket_peer: WebSocketPeer
	var can_close_gracefully := previous_peer is WebSocketMultiplayerPeer \
		and previous_mode == &"online_client" \
		and _active \
		and not _connection_pending
	if can_close_gracefully:
		previous_websocket_peer = (previous_peer as WebSocketMultiplayerPeer).get_peer(1)

	_reset_session_state()
	if can_close_gracefully:
		_intentional_shutdown = true
		_closing_peer = previous_peer as WebSocketMultiplayerPeer
		# Detach before initiating the WebSocket close handshake. The normal
		# MultiplayerAPI packet pump must not send while the socket is closing.
		if multiplayer.multiplayer_peer == _closing_peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_closing_peer.disconnect_peer(1, false)
		await _finish_client_websocket_shutdown(_closing_peer, previous_websocket_peer)
	elif previous_peer != null:
		if multiplayer.multiplayer_peer == previous_peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		previous_peer.close()
	elif not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

	if show_status:
		status_changed.emit("Desconectado.")

func _finish_client_websocket_shutdown(peer: WebSocketMultiplayerPeer, remote_peer: WebSocketPeer) -> void:
	var clean_close := remote_peer == null
	var deadline := get_tree().create_timer(2.0)
	while deadline.time_left > 0.0 and not clean_close:
		# MultiplayerAPI is detached, so poll the WebSocket directly until its
		# close handshake reaches STATE_CLOSED or the bounded timeout expires.
		remote_peer.poll()
		clean_close = remote_peer.get_ready_state() == WebSocketPeer.STATE_CLOSED
		if clean_close:
			break
		await get_tree().process_frame
	if multiplayer.multiplayer_peer == peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer.close()
	if _closing_peer == peer:
		_closing_peer = null
		_intentional_shutdown = false
	print("JUNTOS_NETWORK_CLOSE: %s" % ("CLEAN" if clean_close else "FORCED_TIMEOUT"))

func _watch_connection_timeout(attempt: int) -> void:
	await get_tree().create_timer(CONNECTION_TIMEOUT_SECONDS).timeout
	if attempt != _connection_attempt or not _connection_pending:
		return
	_connection_pending = false
	shutdown(false)
	status_changed.emit("Tiempo de espera agotado. Comprueba el servidor, la dirección y tu conexión.")
	connection_failed.emit()

func _on_peer_connected(peer_id: int) -> void:
	if _mode == &"online_server":
		if _authenticated_peers.has(peer_id):
			return
		if multiplayer.get_peers().size() > MAX_PLAYERS:
			if _peer != null:
				_peer.disconnect_peer(peer_id, true)
			return
		_pending_auth_peers[peer_id] = true
		print("JUNTOS_SERVER: conexión entrante %d; esperando código privado." % peer_id)
		_watch_authentication_timeout(peer_id)
		return
	peer_connected.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if _intentional_shutdown:
		return
	_pending_auth_peers.erase(peer_id)
	if _mode == &"online_server":
		if not _authenticated_peers.has(peer_id):
			return
		_authenticated_peers.erase(peer_id)
	peer_disconnected.emit(peer_id)

func _on_connected_to_server() -> void:
	if _mode == &"online_client":
		status_changed.emit("Conexión segura establecida. Validando el código privado…")
		rpc_id(1, "request_room_auth", _pending_room_code)
		return
	_connection_pending = false
	_connection_attempt += 1
	status_changed.emit("Conectado a la partida local.")
	connected_to_server.emit()

func _on_connection_failed() -> void:
	_connection_pending = false
	_active = false
	status_changed.emit("No se pudo conectar. Revisa la dirección, la red y que el anfitrión esté disponible.")
	connection_failed.emit()

func _on_server_disconnected() -> void:
	if _intentional_shutdown:
		return
	_connection_pending = false
	_active = false
	status_changed.emit("Se ha perdido la conexión con el servidor.")
	server_disconnected.emit()

@rpc("any_peer", "call_remote", "reliable")
func request_room_auth(room_code: String) -> void:
	if _mode != &"online_server" or not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	# Only the first authentication attempt for a pending connection is accepted.
	# This prevents repeated code guesses on the same WebSocket session.
	if peer_id <= 1 or not _pending_auth_peers.has(peer_id):
		return
	if _authenticated_peers.has(peer_id) or not multiplayer.get_peers().has(peer_id):
		return
	var accepted := room_code == _server_room_code and _authenticated_peers.size() < MAX_PLAYERS
	var message := "Código correcto. Entrando en la partida…" if accepted else "Código incorrecto o la partida ya está llena."
	_pending_auth_peers.erase(peer_id)
	if accepted:
		_authenticated_peers[peer_id] = true
		rpc_id(peer_id, "receive_room_auth_result", true, message)
		peer_connected.emit(peer_id)
		print("JUNTOS_SERVER: jugador %d autenticado (%d/%d)." % [peer_id, _authenticated_peers.size(), MAX_PLAYERS])
	else:
		rpc_id(peer_id, "receive_room_auth_result", false, message)
		_disconnect_rejected_peer_later(peer_id)

func _watch_authentication_timeout(peer_id: int) -> void:
	await get_tree().create_timer(10.0).timeout
	if _mode == &"online_server" and _pending_auth_peers.has(peer_id):
		_pending_auth_peers.erase(peer_id)
		if _peer != null and multiplayer.get_peers().has(peer_id):
			_peer.disconnect_peer(peer_id, true)

func _disconnect_rejected_peer_later(peer_id: int) -> void:
	await get_tree().create_timer(0.8).timeout
	if _peer != null and multiplayer.get_peers().has(peer_id):
		_peer.disconnect_peer(peer_id, true)

@rpc("authority", "call_remote", "reliable")
func receive_room_auth_result(accepted: bool, message: String) -> void:
	if _mode != &"online_client":
		return
	status_changed.emit(message)
	_connection_pending = false
	_connection_attempt += 1
	if accepted:
		_pending_room_code = ""
		connected_to_server.emit()
	else:
		_active = false
		connection_failed.emit()
