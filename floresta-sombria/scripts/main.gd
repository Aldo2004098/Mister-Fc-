extends Node3D
## Monta o mundo da Floresta Sombria: terreno com névoa, árvores, cabana,
## lago, cemitério e mina abandonada. Tudo é gerado em código, sem arquivos
## de modelo 3D, para o jogo abrir rápido e ficar leve no celular.

const WORLD_HALF := 100.0      # o mapa vai de -100 a +100 em X e Z (metros)
const GRID := 120              # quadriláteros do terreno por lado
const TREE_COUNT := 260

const SPAWN_POS := Vector3(0, 0, 4)
const CABIN_POS := Vector3(-22, 0, -26)
const LAKE_POS := Vector3(28, 0, 14)
const CEMETERY_POS := Vector3(-36, 0, 30)
const MINE_POS := Vector3(42, 0, -36)

var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 2024
	noise.seed = 2024
	noise.frequency = 0.018
	noise.fractal_octaves = 3

	_build_environment()
	_build_terrain()
	_build_trees()
	_build_cabin()
	_build_lake()
	_build_cemetery()
	_build_mine()
	_spawn_player()


# ---------- Ambiente: céu escuro, névoa e luar fraco ----------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.12, 0.11)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.08, 0.07)
	env.fog_density = 0.028

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 0.85)
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-60, 30, 0)
	moon.shadow_enabled = false   # sombra desligada para ganhar desempenho
	add_child(moon)


# ---------- Altura do terreno ----------

## Altura do chão em um ponto (x, z). Usada pelo terreno, pelas árvores e
## pelo posicionamento dos locais.
func height_at(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 4.0
	h += noise.get_noise_2d(x * 3.1, z * 3.1) * 0.4

	# Lago: o centro fica abaixo do nível da água (y = -0.9)
	var dl := Vector2(x - LAKE_POS.x, z - LAKE_POS.z).length()
	var kl := clampf(1.0 - (dl - 5.0) / 6.0, 0.0, 1.0)
	h = lerpf(h, -1.6, kl)

	# Cabana, cemitério, mina e ponto de nascimento ficam planos
	for p in [CABIN_POS, CEMETERY_POS, MINE_POS, SPAWN_POS]:
		var d := Vector2(x - p.x, z - p.z).length()
		var k := clampf(1.0 - (d - 6.0) / 6.0, 0.0, 1.0)
		h = lerpf(h, 0.0, k)
	return h


func _normal_at(x: float, z: float) -> Vector3:
	var e := 0.5
	var dx := height_at(x + e, z) - height_at(x - e, z)
	var dz := height_at(x, z + e) - height_at(x, z - e)
	return Vector3(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)).normalized()


# ---------- Terreno ----------

func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := WORLD_HALF * 2.0 / GRID
	for j in GRID:
		for i in GRID:
			_emit_ground(st, i, j, step)
			_emit_ground(st, i, j + 1, step)
			_emit_ground(st, i + 1, j, step)
			_emit_ground(st, i + 1, j, step)
			_emit_ground(st, i, j + 1, step)
			_emit_ground(st, i + 1, j + 1, step)

	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.15, 0.09)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # evita terreno invisível
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	mi.create_trimesh_collision()   # o jogador anda e pisa no terreno


func _emit_ground(st: SurfaceTool, i: int, j: int, step: float) -> void:
	var x := -WORLD_HALF + i * step
	var z := -WORLD_HALF + j * step
	st.set_normal(_normal_at(x, z))
	st.add_vertex(Vector3(x, height_at(x, z), z))


# ---------- Árvores (MultiMesh para desempenho) ----------

func _near_landmark(p: Vector3, radius: float) -> bool:
	for lm in [CABIN_POS, CEMETERY_POS, MINE_POS, SPAWN_POS]:
		if Vector2(p.x - lm.x, p.z - lm.z).length() < radius:
			return true
	return Vector2(p.x - LAKE_POS.x, p.z - LAKE_POS.z).length() < 14.0


func _build_trees() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 4.0
	trunk_mesh.material = _mat(Color(0.11, 0.08, 0.06), 1.0)

	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.0
	crown_mesh.bottom_radius = 1.9
	crown_mesh.height = 5.5
	crown_mesh.material = _mat(Color(0.04, 0.08, 0.05), 1.0)

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = TREE_COUNT

	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = crown_mesh
	crowns.instance_count = TREE_COUNT

	var placed := 0
	var tries := 0
	while placed < TREE_COUNT and tries < TREE_COUNT * 20:
		tries += 1
		var x := rng.randf_range(-WORLD_HALF + 4.0, WORLD_HALF - 4.0)
		var z := rng.randf_range(-WORLD_HALF + 4.0, WORLD_HALF - 4.0)
		var p := Vector3(x, height_at(x, z), z)
		if _near_landmark(Vector3(x, 0, z), 9.0):
			continue

		var s := rng.randf_range(0.8, 1.3)
		var basis := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		trunks.set_instance_transform(placed, Transform3D(basis, p + Vector3(0, 2.0 * s, 0)))
		crowns.set_instance_transform(placed, Transform3D(basis, p + Vector3(0, 5.0 * s, 0)))

		# Colisão simples: um cilindro por árvore
		var body := StaticBody3D.new()
		body.position = p
		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.3 * s
		cyl.height = 4.0 * s
		col.shape = cyl
		col.position = Vector3(0, 2.0 * s, 0)
		body.add_child(col)
		add_child(body)
		placed += 1

	trunks.visible_instance_count = placed
	crowns.visible_instance_count = placed
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = trunks
	add_child(tmi)
	var cmi := MultiMeshInstance3D.new()
	cmi.multimesh = crowns
	add_child(cmi)


# ---------- Cabana abandonada ----------

func _build_cabin() -> void:
	var root := Node3D.new()
	root.position = CABIN_POS
	add_child(root)

	var wood := _mat(Color(0.22, 0.14, 0.08), 0.9)
	var dark := _mat(Color(0.10, 0.07, 0.05), 0.95)
	_add_box(root, Vector3(0, 1.3, 0), Vector3(6, 2.6, 5), wood, true)
	# Telhado em duas águas
	_add_box(root, Vector3(-1.7, 3.3, 0), Vector3(3.6, 0.2, 5.6), dark, true, Vector3(0, 0, 25))
	_add_box(root, Vector3(1.7, 3.3, 0), Vector3(3.6, 0.2, 5.6), dark, true, Vector3(0, 0, -25))
	# Porta escura na frente
	_add_box(root, Vector3(0, 1.0, 2.55), Vector3(1.0, 2.0, 0.1), dark, false)


# ---------- Lago ----------

func _build_lake() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(22, 22)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.04, 0.10, 0.14)
	water.metallic = 0.2
	water.roughness = 0.08
	pm.material = water

	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = LAKE_POS + Vector3(0, -0.9, 0)
	add_child(mi)


# ---------- Cemitério ----------

func _build_cemetery() -> void:
	var root := Node3D.new()
	root.position = CEMETERY_POS
	add_child(root)

	var stone := _mat(Color(0.28, 0.28, 0.30), 0.95)
	for r in 3:
		for c in 4:
			var x := -4.5 + c * 3.0
			var z := -3.0 + r * 3.0
			var h := rng.randf_range(0.9, 1.2)
			_add_box(root, Vector3(x, h * 0.5, z), Vector3(0.7, h, 0.18), stone, true,
				Vector3(0, rng.randf_range(-12.0, 12.0), 0))
	# Cruz grande no fundo
	_add_box(root, Vector3(0, 1.6, -5), Vector3(0.25, 3.2, 0.25), stone, false)
	_add_box(root, Vector3(0, 2.6, -5), Vector3(1.4, 0.25, 0.25), stone, false)


# ---------- Mina abandonada ----------

func _build_mine() -> void:
	var root := Node3D.new()
	root.position = MINE_POS
	add_child(root)

	var wood := _mat(Color(0.20, 0.13, 0.07), 0.95)
	_add_box(root, Vector3(-1.6, 1.5, 0), Vector3(0.4, 3.0, 0.4), wood, true)
	_add_box(root, Vector3(1.6, 1.5, 0), Vector3(0.4, 3.0, 0.4), wood, true)
	_add_box(root, Vector3(0, 3.1, 0), Vector3(3.6, 0.4, 0.4), wood, false)
	# Boca escura do túnel
	_add_box(root, Vector3(0, 1.4, -1.5), Vector3(3.0, 2.8, 0.1), _mat(Color(0.01, 0.01, 0.01), 1.0), false)


# ---------- Utilidades ----------

func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid := true, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)

	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		col.shape = bs
		body.add_child(col)
		parent.add_child(body)


# ---------- Jogador e interface ----------

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.set_script(preload("res://scripts/player.gd"))
	player.position = SPAWN_POS + Vector3(0, 0.1, 0)
	add_child(player)

	var hud := CanvasLayer.new()
	hud.set_script(preload("res://scripts/hud.gd"))
	add_child(hud)
	hud.setup(player)
