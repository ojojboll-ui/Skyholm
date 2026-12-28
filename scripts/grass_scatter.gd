extends RefCounted
## Grass for one tile: a fixed, even scatter of tufts at full density. The
## grass shader reads the terrain texture to decide, per tuft, how high to
## stand it and whether it grows at all, so sculpting and painting move and
## thin the lawn without rebuilding anything here.

const IslandData := preload("res://scripts/island_data.gd")
const MeshUtil := preload("res://scripts/mesh_util.gd")
const SPACING := 0.12
## papercraft: fewer, bigger tufts of cut paper
const PAPER_SPACING := 0.2
## Where the clumps grow: noise over the lawn, cut at PATCH_CUT.
const PATCH_FREQ := 0.45
const PATCH_CUT := 0.12
static var _patches: FastNoiseLite

static var _clump: ArrayMesh


static func build_tile(ti: int, tj: int, material: Material) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + tj * 97 + ti
	var span: float = IslandData.TILE * IslandData.CELL
	var x0: float = -IslandData.SIZE * 0.5 + ti * span
	var z0: float = -IslandData.SIZE * 0.5 + tj * span
	var sp := PAPER_SPACING if MeshUtil.paper() else SPACING
	var n := int(round(span / sp))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	if _clump == null:
		_clump = _paper_clump() if MeshUtil.paper() else _clump_mesh()
	mm.mesh = _clump
	if _patches == null:
		_patches = FastNoiseLite.new()
		_patches.seed = 7
		_patches.frequency = PATCH_FREQ
	# papercraft: the grass grows in clumps and patches, not as a fur over the
	# whole lawn; the painted ground does the rest
	var at: Array[Transform3D] = []
	var data: Array[Color] = []
	for j in n:
		for i in n:
			var x := x0 + (i + rng.randf()) * sp
			var z := z0 + (j + rng.randf()) * sp
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(0.8, 1.2), 1.0, rng.randf_range(0.8, 1.2)))
			var grow := rng.randf()
			var tall := rng.randf()
			if _patches.get_noise_2d(x, z) < PATCH_CUT:
				continue
			at.append(Transform3D(basis, Vector3(x, 0.0, z)))
			# root position, chance to grow, and height variation
			data.append(Color(x, z, grow, tall))
	mm.instance_count = at.size()
	for k in at.size():
		mm.set_instance_transform(k, at[k])
		mm.set_instance_custom_data(k, data[k])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(x0, IslandData.MIN_HEIGHT - 1.0, z0), Vector3(span, IslandData.MAX_HEIGHT - IslandData.MIN_HEIGHT + 2.0, span))
	return node


## A tuft of six tapered blades leaning outward. uv.y is height along the
## blade, colour.r a per-blade shade so the tuft is not one flat green.
static func _clump_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	for b in 6:
		var ang := rng.randf() * TAU
		var radial := Vector3(cos(ang), 0.0, sin(ang))
		var off := radial * rng.randf_range(0.0, 0.06)
		var lean := radial * rng.randf_range(0.04, 0.13)
		var face := ang + PI * 0.5 + rng.randf_range(-0.6, 0.6)
		var side := Vector3(cos(face), 0.0, sin(face))
		var h := rng.randf_range(0.16, 0.3)
		var w := rng.randf_range(0.024, 0.036)
		var shade := rng.randf()
		var up := (lean.normalized() * 0.4 + Vector3.UP).normalized()
		var base := verts.size()
		for k in 3:
			var t := k / 3.0
			var c := off + Vector3(0.0, h * t, 0.0) + lean * t * t
			var half := w * (1.0 - t * 0.7) * 0.5
			verts.append(c - side * half)
			verts.append(c + side * half)
			uvs.append(Vector2(0.0, t))
			uvs.append(Vector2(1.0, t))
		verts.append(off + Vector3(0.0, h, 0.0) + lean)
		uvs.append(Vector2(0.5, 1.0))
		for k in 7:
			nrm.append(up)
			colors.append(Color(shade, 0.0, 0.0))
		for k in 2:
			var a := base + 2 * k
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		idx.append_array([base + 4, base + 6, base + 5])
	var mesh := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Papercraft: a tuft is three strips of paper cut into a fringe of pointed
## teeth, standing crossed at 60 degrees, each creased down its middle so its
## two halves catch the light differently. uv.y is height, colour.r a shade
## per tooth, colour.g which half of the crease.
static func _paper_clump() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for s in 3:
		var ang := s * PI / 3.0 + rng.randf_range(-0.25, 0.25)
		var side := Vector3(cos(ang), 0.0, sin(ang))
		var out := Vector3(-side.z, 0.0, side.x)
		var w := rng.randf_range(0.2, 0.26)
		var teeth := 3 + (s % 2)
		var crease := rng.randf_range(0.025, 0.045) * (1.0 if s % 2 == 0 else -1.0)
		for k in teeth:
			var a := (float(k) / teeth - 0.5) * w
			var b := (float(k + 1) / teeth - 0.5) * w
			# the middle teeth stand tallest, the tips lean out from the middle
			var mid := (a + b) * 0.5
			var h := rng.randf_range(0.13, 0.2) * (1.0 - absf(mid) / w * 0.6)
			var tip := side * (mid + mid * 0.5) + Vector3(0.0, h, 0.0) + out * crease * 0.5
			var pa := side * a + out * crease * (1.0 - absf(a) / (w * 0.5))
			var pb := side * b + out * crease * (1.0 - absf(b) / (w * 0.5))
			var shade := rng.randf()
			var half := 0.0 if mid < 0.0 else 1.0
			for p in [pa, tip, pb]:
				verts.append(p)
				colors.append(Color(shade, half, 0.0))
			uvs.append_array([Vector2(0.0, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	var mesh := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3.UP)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
