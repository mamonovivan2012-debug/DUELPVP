extends Node3D
var cam: Camera3D
var men: Array[Node3D] = []
var fx_root: Node3D
var arena_root: Node3D
var env: Environment
var active_arena: int = -1

func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.albedo_texture = tex
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.roughness = 0.72
    if c.a < 1.0:
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m

func _add(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = mat
    n.position = pos
    (parent if parent else self).add_child(n)
    return n

func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = top
    c.bottom_radius = bottom
    c.height = h
    return c

func w(p: Vector2, y: float = 0.0) -> Vector3:
    return Vector3((p.x - 800.0) * 0.02, y, (p.y - 450.0) * 0.02)

# Painted 4K arena raised into a 3D relief. All coordinates below are texture UVs.
const SIZE := Vector2(31.3, 17.6)
const CENTER := Vector2(0.497, 0.485)
const RADIUS := Vector2(0.255, 0.34)
const BRAZIERS: Array[Vector2] = [Vector2(0.262, 0.243), Vector2(0.733, 0.251), Vector2(0.253, 0.663), Vector2(0.742, 0.671), Vector2(0.403, 0.871), Vector2(0.592, 0.871), Vector2(0.428, 0.094), Vector2(0.575, 0.094)]

func _ready() -> void:
    cam = Camera3D.new()
    cam.fov = 42
    add_child(cam)
    env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#0d0a10")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_energy = 0.7
    env.glow_enabled = true
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
    sun.light_color = Color("#ffe2c0")
    sun.light_energy = 0.9
    add_child(sun)
    arena_root = Node3D.new()
    add_child(arena_root)
    for i in range(2):
        var holder := Node3D.new()
        add_child(holder)
        for k in range(5):
            var model: Node3D = load("res://assets/models/hero%d.glb" % k).instantiate()
            holder.add_child(model)
        men.append(holder)
    fx_root = Node3D.new()
    add_child(fx_root)

func _height(uv: Vector2) -> float:
    var r: float = ((uv - CENTER) / RADIUS).length()
    # Terraces around the flat fighting floor, then the outer wall.
    var h: float = 0.45 * smoothstep(1.05, 1.09, r) + 0.55 * smoothstep(1.18, 1.22, r) + 1.3 * smoothstep(1.36, 1.46, r)
    # The near side stays low so it never hides the fighters.
    h *= lerpf(1.0, 0.3, smoothstep(0.55, 0.8, uv.y))
    # Stairways are smooth ramps instead of terraces.
    var stair: float = 1.0 - smoothstep(0.035, 0.055, absf(uv.x - CENTER.x))
    h = lerpf(h, clampf(r - 1.0, 0.0, 1.0) * (1.6 if uv.y < 0.5 else 0.4), stair)
    for p in BRAZIERS:
        var d: float = ((uv - p) * Vector2(1.78, 1.0)).length()
        h += 0.7 * (1.0 - smoothstep(0.028, 0.04, d))
    return h

func _at(uv: Vector2) -> Vector3:
    return Vector3((uv.x - CENTER.x) * SIZE.x, _height(uv), (uv.y - CENTER.y) * SIZE.y)

func _relief(tex: Texture2D) -> void:
    var cols: int = 420
    var rows: int = 236
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var ids := PackedInt32Array()
    for y in range(rows + 1):
        for x in range(cols + 1):
            var uv := Vector2(float(x) / cols, float(y) / rows)
            verts.append(_at(uv))
            uvs.append(uv)
    for y in range(rows):
        for x in range(cols):
            var i: int = y * (cols + 1) + x
            ids.append_array(PackedInt32Array([i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1]))
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = ids
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    # Unshaded: light and shadow are already painted into the art.
    var m := _mat(Color.WHITE, tex)
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    _add(mesh, Vector3.ZERO, m, arena_root)

func _fire(pos: Vector3, c: Color) -> void:
    var soft := Gradient.new()
    soft.set_color(0, Color(1, 1, 1, 1))
    soft.set_color(1, Color(1, 1, 1, 0))
    var tex := GradientTexture2D.new()
    tex.gradient = soft
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    m.vertex_color_use_as_albedo = true
    m.albedo_texture = tex
    var quad := QuadMesh.new()
    quad.size = Vector2(0.55, 0.75)
    quad.material = m
    var p := CPUParticles3D.new()
    p.mesh = quad
    p.position = pos
    p.amount = 24
    p.lifetime = 0.7
    p.preprocess = 0.7
    p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    p.emission_sphere_radius = 0.16
    p.direction = Vector3.UP
    p.spread = 12.0
    p.gravity = Vector3(0, 1.2, 0)
    p.initial_velocity_min = 0.4
    p.initial_velocity_max = 1.1
    p.scale_amount_min = 0.4
    p.scale_amount_max = 1.0
    p.color = Color(c.r, c.g, c.b, 0.65)
    arena_root.add_child(p)

func _build_arena(index: int) -> void:
    active_arena = clampi(index, 0, 2)
    for child in arena_root.get_children():
        arena_root.remove_child(child)
        child.queue_free()
    var paths: Array[String] = ["res://assets/arenas/citadel.jpg", "res://assets/arenas/forest.jpg", "res://assets/arenas/abyss.jpg"]
    var fire: Color = [Color("#ff8a24"), Color("#b4ff4a"), Color("#a66bff")][active_arena]
    env.ambient_light_color = [Color("#d8bda8"), Color("#a9c8a8"), Color("#a79ad8")][active_arena]
    _relief(load(paths[active_arena]))
    for uv in BRAZIERS:
        var pos: Vector3 = _at(uv) + Vector3(0, 0.25, 0)
        _fire(pos, fire)
        if uv.y > 0.2 and uv.y < 0.8:
            var light := OmniLight3D.new()
            light.position = pos + Vector3(0, 0.6, 0)
            light.light_color = fire
            light.light_energy = 1.2
            light.omni_range = 7.0
            arena_root.add_child(light)

func _ring(p: Vector2, r: float, c: Color) -> void:
    var t := TorusMesh.new()
    t.inner_radius = max(0.05, r - 0.12)
    t.outer_radius = r + 0.05
    _add(t, w(p, 0.15), _mat(c), fx_root)

func sync(g: Node) -> void:
    var t: float = Time.get_ticks_msec() * 0.001
    var fighting: bool = g.mode != g.Mode.MENU
    if active_arena != g.arena_index:
        _build_arena(g.arena_index)
    var a: float = 0.0 if fighting else sin(t * 0.12) * 0.14
    var dist: float = 10.0 if fighting else 10.5
    cam.position = Vector3(sin(a) * dist, 17.0 if fighting else 16.0, cos(a) * dist)
    cam.look_at(Vector3(0, 0, 0.5))
    cam.h_offset = 0.0
    for n in fx_root.get_children():
        fx_root.remove_child(n)
        n.queue_free()
    for i in range(2):
        var s: Node3D = men[i]
        s.visible = fighting
        if not fighting: continue
        var p: Vector2 = g.p1 if i == 0 else g.p2
        var hero: int = g.char1 if i == 0 else g.char2
        var archetype: int = g._fighter_type(hero)
        for k in range(5):
            s.get_child(k).visible = k == archetype
        var moving: bool = g.fighter_motion[i] > 0.0
        var step: float = sin(t * (11.5 if moving else 2.0) + float(i) * 0.7)
        var attack_ratio: float = clampf(g.attack_flash[i] / 0.22, 0.0, 1.0)
        var attack_progress: float = 1.0 - attack_ratio
        var attack_pose: float = sin(attack_progress * PI)
        var hit_ratio: float = clampf(g.hit_flash[i] / 0.28, 0.0, 1.0)
        var float_y: float = 0.3 if hero == 4 else 0.0
        var walk_bob: float = absf(step) * (0.25 if moving else 0.035)
        var forward: Vector3 = Vector3(g.facing[i].x, 0, g.facing[i].y)
        s.position = w(p, float_y + walk_bob + attack_pose * 0.10)
        s.position += forward * (attack_pose * 0.62 - hit_ratio * 0.22)
        var body_lean: float = (step * 0.10 if moving else 0.015 * sin(t * 2.0))
        body_lean -= attack_pose * 0.22
        body_lean += hit_ratio * 0.16
        s.rotation = Vector3(-0.3 - attack_pose * 0.10, g.facing[i].x * 0.6, body_lean - g.facing[i].x * attack_pose * 0.22)
        var body_scale: float = 2.9 + attack_pose * 0.10 - hit_ratio * 0.08
        s.scale = Vector3(body_scale * (1.0 + absf(step) * 0.018), body_scale * (1.0 - attack_pose * 0.035), body_scale)
        _add(_cyl(0.6, 0.6, 0.02), w(p, 0.03), _mat(Color(0.2, 0.7, 1, 0.45) if i == 0 else Color(1, 0.25, 0.2, 0.45)), fx_root)
    if not fighting: return
    for z in g.dark_zones:
        if z.is_empty(): continue
        var r: float = z.radius * 0.02
        _add(_cyl(r, r, 0.02), w(z.center, 0.05), _mat(Color(0.3, 0.05, 0.5, 0.4)), fx_root)
        for n in range(8):
            var q: Vector2 = z.center + Vector2.from_angle(TAU * n / 8.0) * z.radius * 0.68
            var arm := _add(_cyl(0.0, 0.25, 1.8), w(q, 0.9), _mat(Color("#5b2a9b")), fx_root)
            arm.rotation.z = sin(t * 4.0 + n) * 0.35
    for f in g.effects:
        var k: float = 1.0 - f.life / f.max
        var size: float = {"slam": 4.5, "shadow_burst": 5.5, "roots": 1.6, "slash": 1.3}.get(f.kind, 0.8)
        _ring(f.pos, 0.2 + size * k, f.color)
