extends Node3D

const PUERTO := 7777
const WorldBuilderScript = preload("res://scripts/world/world_builder.gd")
const PlayerFactoryScript = preload("res://scripts/player/player_factory.gd")
const MainMenuScript = preload("res://scripts/ui/main_menu.gd")

const BOTONES := [Vector3(-3, 0, -6), Vector3(3, 0, -16)]

var jugadores: Dictionary = {}
var destinos: Dictionary = {}
var yo: CharacterBody3D
var camara: Camera3D
var menu_ui: CanvasLayer
var menu: Control
var aviso: Label
var ip_texto: LineEdit
var puerta: Node3D
var barra: Node3D
var dedo := -1
var origen := Vector2.ZERO
var palanca := Vector2.ZERO
var saltar := false
var aturdido := 0.0
var control_z := 0.0
var saliendo := false
var corazones: Array[Node3D] = []


func _ready() -> void:
	crear_mundo()
	crear_menu()
	multiplayer.peer_connected.connect(crear_jugador)
	multiplayer.connected_to_server.connect(empezar)
	multiplayer.connection_failed.connect(reiniciar)
	multiplayer.server_disconnected.connect(reiniciar)
	multiplayer.peer_disconnected.connect(func(_id: int) -> void: reiniciar())


func crear_mundo() -> void:
	var world_data: Dictionary = WorldBuilderScript.new().build(self)
	puerta = world_data["door"]
	barra = world_data["bar"]
	corazones = world_data["hearts"]
	camara = world_data["camera"]


func crear_menu() -> void:
	menu_ui = MainMenuScript.new()
	add_child(menu_ui)
	menu = menu_ui.menu_panel
	aviso = menu_ui.status_label
	ip_texto = menu_ui.ip_input
	menu_ui.host_requested.connect(crear_partida)
	menu_ui.join_requested.connect(_unirse_a_direccion)


func _unirse_a_direccion(address: String) -> void:
	ip_texto.text = address
	unirse()


func crear_partida() -> void:
	var red := ENetMultiplayerPeer.new()
	if red.create_server(PUERTO, 1) != OK:
		aviso.text = "No se pudo crear la partida"
		return
	multiplayer.multiplayer_peer = red
	empezar()
	var ips := PackedStringArray()
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			ips.append(ip)
	aviso.text = "Tu IP: " + (" o ".join(ips) if not ips.is_empty() else "No se detectó una IP Wi-Fi")


func unirse() -> void:
	var address := ip_texto.text.strip_edges()
	if address.is_empty():
		aviso.text = "Escribe la IP de quien ha creado la partida"
		return
	var red := ENetMultiplayerPeer.new()
	if red.create_client(address, PUERTO) != OK:
		aviso.text = "IP no válida"
		return
	multiplayer.multiplayer_peer = red
	aviso.text = "Conectando..."


func empezar() -> void:
	menu_ui.show_game(true)
	aviso.text = ""
	crear_jugador(multiplayer.get_unique_id())
	yo = jugadores[multiplayer.get_unique_id()]


func crear_jugador(id: int) -> void:
	if jugadores.has(id):
		return
	var player := PlayerFactoryScript.create_player(id)
	player.position = Vector3(-1.5 if id == 1 else 1.5, 1, 0)
	add_child(player)
	jugadores[id] = player


func reiniciar() -> void:
	if saliendo:
		return
	saliendo = true
	multiplayer.set_deferred("multiplayer_peer", null)
	get_tree().reload_current_scene.call_deferred()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func mover(pos: Vector3) -> void:
	destinos[multiplayer.get_remote_sender_id()] = pos


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x / 2:
				dedo = event.index
				origen = event.position
			else:
				saltar = true
		elif event.index == dedo:
			dedo = -1
			palanca = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == dedo:
		palanca = ((event.position - origen) / 100.0).limit_length(1.0)


func _physics_process(delta: float) -> void:
	if barra != null:
		barra.rotate_y(delta * 1.8)
	if yo == null or saliendo:
		return

	var direction := (Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + palanca).limit_length(1.0)
	aturdido -= delta
	if aturdido <= 0.0:
		yo.velocity.x = direction.x * 6.0
		yo.velocity.z = direction.y * 6.0
	yo.velocity.y -= 20.0 * delta

	if yo.is_on_floor() and (saltar or Input.is_action_just_pressed("ui_accept")):
		yo.velocity.y = 8.0
	saltar = false

	var hit_local := barra.to_local(yo.position)
	if abs(hit_local.x) < 5.0 and abs(hit_local.z) < 0.6 and yo.position.y < 1.4:
		yo.velocity = Vector3(0, 5, 9)
		aturdido = 0.5

	yo.move_and_slide()
	_actualizar_animacion(direction)

	if yo.is_on_floor():
		if yo.position.z < -23.0:
			control_z = -25.0
		elif yo.position.z < -13.0:
			control_z = -14.0
	if yo.position.y < -6.0:
		yo.position = Vector3(0, 2, control_z)
		yo.velocity = Vector3.ZERO

	camara.position = yo.position + Vector3(0, 7, 9)
	if jugadores.size() == 2:
		mover.rpc(yo.position)

	var abierta := false
	var jugadores_en_meta := 0
	for id in jugadores:
		var player: CharacterBody3D = jugadores[id]
		if player != yo and destinos.has(id):
			player.position = player.position.lerp(destinos[id], 0.4)
		for button_position in BOTONES:
			if Vector2(player.position.x - button_position.x, player.position.z - button_position.z).length() < 1.2 and player.position.y < 1.5:
				abierta = true
		if player.position.z < -37.5:
			jugadores_en_meta += 1

	var collected := 0
	for heart in corazones:
		heart.rotate_y(delta * 2.0)
		for player in jugadores.values():
			if player.position.distance_to(heart.position) < 1.0:
				heart.visible = false
		if not heart.visible:
			collected += 1

	puerta.visible = not abierta
	puerta.get_child(1).disabled = abierta
	if jugadores_en_meta == 2:
		aviso.text = "¡Lo habéis conseguido juntos!"
	elif jugadores.size() == 2:
		aviso.text = "Corazones: %d/3" % collected


func _actualizar_animacion(direction: Vector2) -> void:
	var animator := yo.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animator == null:
		return
	var target_animation := "Jump" if not yo.is_on_floor() else ("Walk" if direction.length() > 0.12 else "Idle")
	if animator.current_animation != target_animation:
		animator.play(target_animation)
