# Archived original Juntos prototype. Preserved for reference only.
extends Node3D

const PUERTO := 7777
const BOTONES := [Vector3(-3, 0, -6), Vector3(3, 0, -16)]
var jugadores := {}
var destinos := {}
var yo: CharacterBody3D
var camara := Camera3D.new()
var menu := VBoxContainer.new()
var aviso := Label.new()
var ip_texto := LineEdit.new()
var puerta: Node3D
var barra: Node3D
var dedo := -1
var origen := Vector2.ZERO
var palanca := Vector2.ZERO
var saltar := false
var aturdido := 0.0
var control_z := 0.0
var saliendo := false
var corazones := []

func _ready():
	crear_mundo()
	crear_menu()
	multiplayer.peer_connected.connect(crear_jugador)
	multiplayer.connected_to_server.connect(empezar)
	multiplayer.connection_failed.connect(reiniciar)
	multiplayer.server_disconnected.connect(reiniciar)
	multiplayer.peer_disconnected.connect(func(_id): reiniciar())

func caja(pos: Vector3, tam: Vector3, color: Color, solida := true) -> Node3D:
	var n := Node3D.new()
	if solida:
		n.free()
		n = StaticBody3D.new()
	var malla := MeshInstance3D.new()
	var forma := BoxMesh.new()
	forma.size = tam
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	forma.material = mat
	malla.mesh = forma
	n.add_child(malla)
	if solida:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = tam
		c.shape = b
		n.add_child(c)
	n.position = pos
	add_child(n)
	return n

func crear_mundo():
	caja(Vector3(0, -0.5, -8), Vector3(10, 1, 24), Color.SEA_GREEN)
	caja(Vector3(0, -0.5, -32), Vector3(10, 1, 18), Color.SEA_GREEN)
	for b in BOTONES:
		caja(b + Vector3(0, 0.05, 0), Vector3(2, 0.1, 2), Color.GOLD, false)
	puerta = caja(Vector3(0, 2.5, -12), Vector3(16, 5, 0.5), Color.SADDLE_BROWN)
	barra = caja(Vector3(0, 0.5, -30), Vector3(10, 0.4, 0.4), Color.RED, false)
	caja(Vector3(0, 0.05, -39), Vector3(10, 0.1, 3), Color.WHITE, false)
	for pos in [Vector3(3, 0.7, -3), Vector3(-3, 0.7, -18), Vector3(4, 0.7, -34)]:
		corazones.append(caja(pos, Vector3(0.5, 0.5, 0.5), Color.DEEP_PINK, false))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sol)
	var cielo := WorldEnvironment.new()
	cielo.environment = Environment.new()
	cielo.environment.background_mode = Environment.BG_COLOR
	cielo.environment.background_color = Color.SKY_BLUE
	cielo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cielo.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	add_child(cielo)
	add_child(camara)
	camara.position = Vector3(0, 7, 9)
	camara.rotation_degrees.x = -35

func crear_menu():
	var capa := CanvasLayer.new()
	add_child(capa)
	aviso.position = Vector2(40, 30)
	aviso.add_theme_font_size_override("font_size", 28)
	capa.add_child(aviso)
	for dato in [["(  ) Arrastra para moverte", Control.PRESET_BOTTOM_LEFT], ["Toca para SALTAR", Control.PRESET_BOTTOM_RIGHT]]:
		var guia := Label.new()
		guia.text = dato[0]
		guia.add_theme_font_size_override("font_size", 30)
		capa.add_child(guia)
		guia.set_anchors_and_offsets_preset(dato[1], Control.PRESET_MODE_MINSIZE, 50)
	menu.position = Vector2(440, 200)
	menu.custom_minimum_size.x = 400
	menu.theme = Theme.new()
	menu.theme.default_font_size = 36
	capa.add_child(menu)
	boton("Crear partida", crear_partida)
	ip_texto.placeholder_text = "IP de tu pareja"
	menu.add_child(ip_texto)
	boton("Unirse", unirse)

func boton(texto: String, accion: Callable):
	var b := Button.new()
	b.text = texto
	b.pressed.connect(accion)
	menu.add_child(b)

func crear_partida():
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
	aviso.text = "Tu IP: " + " o ".join(ips)

func unirse():
	var red := ENetMultiplayerPeer.new()
	if red.create_client(ip_texto.text.strip_edges(), PUERTO) != OK:
		aviso.text = "IP no válida"
		return
	multiplayer.multiplayer_peer = red
	aviso.text = "Conectando..."

func empezar():
	menu.hide()
	aviso.text = ""
	crear_jugador(multiplayer.get_unique_id())
	yo = jugadores[multiplayer.get_unique_id()]

func crear_jugador(id: int):
	if jugadores.has(id):
		return
	var p := CharacterBody3D.new()
	var malla := MeshInstance3D.new()
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.4
	capsula.height = 1.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.HOT_PINK if id == 1 else Color.DODGER_BLUE
	capsula.material = mat
	malla.mesh = capsula
	p.add_child(malla)
	var c := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.4
	forma.height = 1.6
	c.shape = forma
	p.add_child(c)
	p.position = Vector3(-1.5 if id == 1 else 1.5, 1, 0)
	add_child(p)
	jugadores[id] = p

func reiniciar():
	if saliendo:
		return
	saliendo = true
	multiplayer.set_deferred("multiplayer_peer", null)
	get_tree().reload_current_scene.call_deferred()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func mover(pos: Vector3):
	destinos[multiplayer.get_remote_sender_id()] = pos

func _unhandled_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < get_viewport().get_visible_rect().size.x / 2:
				dedo = e.index
				origen = e.position
			else:
				saltar = true
		elif e.index == dedo:
			dedo = -1
			palanca = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == dedo:
		palanca = ((e.position - origen) / 100.0).limit_length(1.0)

func _physics_process(delta):
	barra.rotate_y(delta * 1.8)
	if yo == null or saliendo:
		return
	var dir := (Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + palanca).limit_length(1.0)
	aturdido -= delta
	if aturdido <= 0:
		yo.velocity.x = dir.x * 6
		yo.velocity.z = dir.y * 6
	yo.velocity.y -= 20 * delta
	if yo.is_on_floor() and (saltar or Input.is_action_just_pressed("ui_accept")):
		yo.velocity.y = 8
	saltar = false
	var golpe := barra.to_local(yo.position)
	if abs(golpe.x) < 5 and abs(golpe.z) < 0.6 and yo.position.y < 1.4:
		yo.velocity = Vector3(0, 5, 9)
		aturdido = 0.5
	yo.move_and_slide()
	if yo.is_on_floor():
		if yo.position.z < -23:
			control_z = -25
		elif yo.position.z < -13:
			control_z = -14
	if yo.position.y < -6:
		yo.position = Vector3(0, 2, control_z)
		yo.velocity = Vector3.ZERO
	camara.position = yo.position + Vector3(0, 7, 9)
	if jugadores.size() == 2:
		mover.rpc(yo.position)
	var abierta := false
	var en_meta := 0
	for id in jugadores:
		var p = jugadores[id]
		if p != yo and destinos.has(id):
			p.position = p.position.lerp(destinos[id], 0.4)
		for b in BOTONES:
			if Vector2(p.position.x - b.x, p.position.z - b.z).length() < 1.2 and p.position.y < 1.5:
				abierta = true
		if p.position.z < -37.5:
			en_meta += 1
	var recogidos := 0
	for c in corazones:
		c.rotate_y(delta * 2)
		for p in jugadores.values():
			if p.position.distance_to(c.position) < 1.0:
				c.visible = false
		if not c.visible:
			recogidos += 1
	puerta.visible = not abierta
	puerta.get_child(1).disabled = abierta
	if en_meta == 2:
		aviso.text = "¡Lo habéis conseguido juntos!"
	elif jugadores.size() == 2:
		aviso.text = "Corazones: %d/3" % recogidos
