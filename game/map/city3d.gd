extends SubViewportContainer
const Shaders := preload("res://map/shaders.gd")
const Festivals := preload("res://map/festivals.gd")
const Harbour := preload("res://map/harbour.gd")
const VehicleMeshes := preload("res://map/vehicle_meshes.gd")
const KitMesh := preload("res://map/kit_mesh.gd")
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const GameSim := preload("res://sim/sim.gd")
## The 3D city: real buildings with windows that light up at night, roads with
## traffic that slows when they jam, the simulation's transit lines glowing above
## the streets, trains you can ride along with, towers that rise as the region
## grows, cranes over construction, a day and night cycle, and fireworks when a
## line opens.
##
## 3D space uses the 2D map's units on the ground plane (x east, z south),
## with y up. One map unit is about 140 m.

signal train_followed(name: String)
signal zone_hovered(i: int)
signal zone_clicked(i: int)
signal ground_clicked(world_pos: Vector2, screen_pos: Vector2)
signal citizen_clicked(i: int)

const World := preload("res://map/world.gd")
const StreetLife := preload("res://map/street_life.gd")
const Citizens := preload("res://map/citizens.gd")
const WW := preload("res://map/waterway.gd")
const M_PER_UNIT := 140.1
const H_EXAG := 1.5          # buildings a little taller than life so the skyline reads

var sim: GameSim
var world: Node2D            # the 2D map, which already holds the decoded OSM data
var vp: SubViewport
var root: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var transit_root: Node3D
var label_root: Node3D
var fx_root: Node3D
var overlay_root: Node3D
var draft_root: Node3D
var built = false

# materials that follow the day/night cycle
var night_mats: Array = []
var bld_mat: ShaderMaterial
var road_mat: ShaderMaterial
var line_mat: ShaderMaterial
var ghost_mat: ShaderMaterial
var water_mat: ShaderMaterial
var veh_mat: ShaderMaterial

# time of day in hours; one full day passes in DAY_SECONDS real seconds
# The city clock: one city day takes DAY_SECONDS real seconds at normal speed
# (24 minutes), so a car at 50 km/h really does cover 50 km in an hour of city time.
const DAY_SECONDS := 1440.0
const SPU := (86400.0 / DAY_SECONDS) / 3600.0 * 1000.0 / M_PER_UNIT   # map units per real second per km/h
var ct = 0.0                 # city seconds elapsed (real seconds x clock_mul)
var clock_mul = 1.0          # 1x, 4x, 16x
var tod0 = 10.5
var tod = 10.5
var citizens: Node3D
var follow_p = -1            # citizen being followed, or -1
var daynight = true
var night = 0.0
var quality = 2              # 0 low, 1 medium, 2 high

# vehicles
var car_mm: MultiMesh
var car_mmi: MultiMeshInstance3D
var cars: Array = []         # [{w: way index, s, dir, lane, v}]
var ways: Array = []         # [{pts: PackedVector3Array, cum: PackedFloat32Array, len, cls, z}]
var train_mm: MultiMesh
var train_mmi: MultiMeshInstance3D
var trains: Array = []       # [{pts, len, u, speed, name, kind, cars, gap, first}]
var cranes: Array = []       # [Node3D]
var buses: Array = []
var bus_mm: MultiMesh
var street: Node3D
var ground_mat: ShaderMaterial
var park_mat: ShaderMaterial
var town_list := []   # Vector4(x, z, radius, density) per area, as the ground shader gets them
var ground_snow = 0.0
var road_wet = 0.0
var weather = "clear"
var weather_t = 0.0
var wx: GPUParticles3D
var wx_pm: ParticleProcessMaterial
var spinners: Array = []    # landmark parts that turn
var landmarks_built = {}

# growth: new towers that rise as zones gain people
var grow_mm: MultiMesh
var grow_sites: Array = []   # per zone: [{p: Vector2, tall: float}]
var grow_shown: Array = []   # per zone: how many are up
var grow_slots: Array = []   # per zone: first instance index
var rising: Array = []       # [{i, t, xf}]
const GROW_MAX := 140        # towers per zone at most

# orbit camera
var target = Vector3(724, 0, 590)
var yaw = deg_to_rad(-20.0)
var pitch = deg_to_rad(52.0)
var dist = 520.0
var t_target = Vector3(724, 0, 590)
var t_dist = 520.0
var t_yaw = deg_to_rad(-20.0)
var follow = -1             # index into trains, or -1
var dragging = 0            # 0 none, 1 pan, 2 rotate
var down_pos = Vector2.ZERO
var t_anim = 0.0
var hover_zone = -1
var hover_t = 0.0
var metric_on = true
var stations: Array = []    # [{p: Vector2, n}]


const LabelDeclutter = preload("res://map/label_declutter.gd")
var declutter = LabelDeclutter.new()


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.handle_input_locally = false
	add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	cam = Camera3D.new()
	cam.near = 0.02
	cam.far = 5000
	cam.fov = 45
	root.add_child(cam)
	cam.make_current()
	_materials()
	_environment()


func setup(s: GameSim, w: Node2D) -> void:
	sim = s
	world = w


## Build the static city the first time the 3D view is shown (it takes a moment).
func ensure_built() -> void:
	if built:
		return
	built = true
	stations = world.stations
	_ground()
	_roads()
	_buildings()
	_trees()
	transit_root = Node3D.new()
	root.add_child(transit_root)
	label_root = Node3D.new()
	root.add_child(label_root)
	fx_root = Node3D.new()
	root.add_child(fx_root)
	overlay_root = Node3D.new()
	root.add_child(overlay_root)
	draft_root = Node3D.new()
	root.add_child(draft_root)
	if Region.has("waterway"):
		_waterway()
	if Region.has("island"):
		_harbour()
	policy_root = Node3D.new()
	root.add_child(policy_root)
	fest_root = Node3D.new()
	root.add_child(fest_root)
	rider_root = Node3D.new()
	root.add_child(rider_root)
	_growth_setup()
	_weather_setup()
	street = StreetLife.new()
	root.add_child(street)
	street.setup(self)
	citizens = Citizens.new()
	root.add_child(citizens)
	citizens.setup(self)
	citizens.said.connect(_citizen_said)
	refresh()
	citizens.populate([2000, 4000, 6000][clampi(quality, 0, 2)])
	growth_update(false)
	policy_update()
	set_quality(quality)


# ---------------------------------------------------------------- look
func _shader_mat(code: String) -> ShaderMaterial:
	var sh = Shader.new()
	sh.code = code
	var m = ShaderMaterial.new()
	m.shader = sh
	night_mats.append(m)
	return m


## A fetched photo texture with mipmaps (the importer leaves them off, and without them
## fine detail shimmers into noise at a distance). Null when the build didn't fetch it.
func _photo(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var t = load(path)
	var img: Image = t.get_image() if t else null
	if img == null:
		return t
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _materials() -> void:
	bld_mat = _shader_mat(Shaders.BUILDING)
	# CC0 brick, stained concrete and roof-tile photos (Poly Haven, fetched by the build)
	var tex_ok := true
	for t in [["brick_tex", "brick"], ["stain_tex", "concrete"], ["tile_tex", "roof"]]:
		var tex = _photo("res://assets/ext/%s/Diffuse.jpg" % t[1])
		if tex:
			bld_mat.set_shader_parameter(t[0], tex)
		else:
			tex_ok = false
	bld_mat.set_shader_parameter("has_tex", 1.0 if tex_ok else 0.0)
	road_mat = _shader_mat(Shaders.ROAD)
	if ResourceLoader.exists("res://assets/ext/asphalt/Diffuse.jpg"):
		road_mat.set_shader_parameter("asphalt", _photo("res://assets/ext/asphalt/Diffuse.jpg"))
		road_mat.set_shader_parameter("has_tex", 1.0)
	line_mat = _shader_mat(Shaders.LINE)
	ghost_mat = _shader_mat(Shaders.LINE)
	ghost_mat.set_shader_parameter("ghost", 1.0)
	ghost_mat.render_priority = 1
	water_mat = _shader_mat(Shaders.WATER)
	veh_mat = _shader_mat(Shaders.VEHICLE)


func _environment() -> void:
	env = Environment.new()
	var sky = Sky.new()
	sky_mat = ShaderMaterial.new()
	var sh = Shader.new()
	sh.code = Shaders.SKY
	sky_mat.shader = sh
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	# fill light comes partly from the sky, so shade is cool blue and sunlight warm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.45
	env.ambient_light_energy = 0.32
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# filmic tone mapping keeps bright skies and night lights from clipping
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color("#c9d8e3")
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.12
	# distant things take on the sky's colour, so depth reads at a glance
	env.fog_aerial_perspective = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.14
	var we = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 60
	sun.shadow_blur = 1.5
	root.add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color("#9fb4e8")
	moon.light_energy = 0.0
	moon.rotation_degrees = Vector3(-55, 140, 0)
	root.add_child(moon)
	_apply_daylight()


## Sun position, light colours, sky and fog for the current time of day.
func _apply_daylight() -> void:
	var h: float = tod if daynight else 13.0
	# sun elevation: up at 6, highest at 13, down at 20
	var elev = sin((h - 6.5) / 14.0 * PI) * 62.0
	var az = lerpf(-100.0, 100.0, clampf((h - 6.0) / 14.0, 0, 1))
	sun.rotation_degrees = Vector3(-maxf(elev, 3.0), az + 180.0, 0)
	var day = clampf((elev + 4.0) / 16.0, 0, 1)            # 0 night, 1 day
	# low warm sun: builds from ~30 degrees down to the horizon (it used to start only below 20)
	var golden = clampf(1.0 - (elev - 5.0) / 26.0, 0, 1) * day
	night = 1.0 - day
	sun.light_energy = 1.9 * day
	sun.light_color = Color(1, 0.95, 0.86).lerp(Color(1, 0.6, 0.32), golden)
	sun.shadow_opacity = 0.92
	sun.visible = day > 0.01
	moon.light_energy = 0.1 * night
	var top = Color(0.30, 0.53, 0.86).lerp(Color(0.02, 0.04, 0.10), night)
	var hor = Color(0.80, 0.87, 0.93).lerp(Color(0.95, 0.66, 0.45), golden * 0.8).lerp(Color(0.06, 0.09, 0.16), night)
	sky_mat.set_shader_parameter("top_col", Vector3(top.r, top.g, top.b))
	sky_mat.set_shader_parameter("hor_col", Vector3(hor.r, hor.g, hor.b))
	var gnd = Color(0.55, 0.53, 0.48).lerp(Color(0.04, 0.05, 0.07), night)
	sky_mat.set_shader_parameter("ground_col", Vector3(gnd.r, gnd.g, gnd.b))
	sky_mat.set_shader_parameter("glow_amt", golden * 1.2)
	sky_mat.set_shader_parameter("night", night)
	# shade stays cool, but warms a little in the golden hour so the whole scene reads as evening
	env.ambient_light_color = Color(0.62, 0.68, 0.78).lerp(Color(0.78, 0.66, 0.56), golden * 0.45).lerp(Color(0.16, 0.2, 0.34), night)
	env.ambient_light_energy = lerpf(0.36, 0.1, night)
	env.ambient_light_sky_contribution = lerpf(0.45, 0.1, night)
	env.fog_light_color = hor
	sky_mat.set_shader_parameter("cloud_t", ct * 0.05)
	var sky_v = Vector3(hor.r, hor.g, hor.b).lerp(Vector3(top.r, top.g, top.b), 0.4)
	if water_mat:
		water_mat.set_shader_parameter("sky_col", sky_v)
	if bld_mat:
		bld_mat.set_shader_parameter("sky_tint", sky_v)
	for m in night_mats:
		m.set_shader_parameter("night", night)
	# fewer lit windows after 11 PM, back up from 5 AM
	var late = 0.0
	if h > 22.5:
		late = clampf(h - 22.5, 0.0, 1.0)
	elif h < 6.0:
		late = clampf(6.0 - h, 0.0, 1.0)
	if bld_mat:
		bld_mat.set_shader_parameter("late", late)


## A miniature-city look up close: soft blur in front of and behind what you're looking at.
## Shadows reach as far as the view needs.
var cam_attr: CameraAttributesPractical


func _tilt_shift() -> void:
	if cam_attr == null:
		cam_attr = CameraAttributesPractical.new()
		cam.attributes = cam_attr
	var on = quality >= 1 and dist < 30.0 and tilt_shift
	cam_attr.dof_blur_far_enabled = on
	cam_attr.dof_blur_near_enabled = on and dist > 2.5
	if on:
		var d = cam.position.distance_to(target)
		cam_attr.dof_blur_far_distance = d * 1.25
		cam_attr.dof_blur_far_transition = d * 1.4
		cam_attr.dof_blur_near_distance = d * 0.55
		cam_attr.dof_blur_near_transition = d * 0.35
		cam_attr.dof_blur_amount = 0.06
	sun.directional_shadow_max_distance = clampf(dist * 3.0, 20.0, 220.0)


var tilt_shift = true


func set_quality(q: int) -> void:
	quality = q
	if not env:
		return
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2
	env.ssr_enabled = q >= 2
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssil_radius = 1.2
	env.ssil_intensity = 0.8
	env.glow_enabled = q >= 1
	sun.shadow_enabled = q >= 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	vp.msaa_3d = Viewport.MSAA_4X if q >= 2 else (Viewport.MSAA_2X if q == 1 else Viewport.MSAA_DISABLED)


static func _mat(col := Color.WHITE, vertex := true, unshaded := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = vertex
	m.vertex_color_is_srgb = true   # vertex colours are written as sRGB like everything else
	m.roughness = 0.95
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if col.a < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _glow_mat(col: Color, strength: float) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = strength
	m.roughness = 0.5
	return m


static func V(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _mesh(st: SurfaceTool, mat: Material, shadows := false, parent: Node3D = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else root).add_child(mi)
	return mi


# ---------------------------------------------------------------- static city
## Flat polygons (water, parks) at height y.
func _flat_polys(st: SurfaceTool, polys: Array, cols: Array, y: float, pre: Array = []) -> void:
	for n in polys.size():
		var pts: PackedVector2Array = polys[n]
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var tri = world.tris_for(pts, pre[n] if n < pre.size() else null)
		st.set_color(cols[n])
		st.set_normal(Vector3.UP)
		var k = 0
		while k + 2 < tri.size():
			st.add_vertex(V(pts[tri[k]], y))
			st.add_vertex(V(pts[tri[k + 1]], y))
			st.add_vertex(V(pts[tri[k + 2]], y))
			k += 3


var water_polys: Array = []   # [{poly, rect}] for keeping new towers out of lakes


const GROUND := Color("#7d9163")   # farmland and lawns


func _ground() -> void:
	var g = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(8000, 8000)
	g.mesh = pm
	g.position = Vector3(700, 0, 600)
	var gm = _shader_mat(Shaders.GROUND)
	# CC0 grass texture from Poly Haven (fetched by the build) as fine detail
	if ResourceLoader.exists("res://assets/ext/grass/Diffuse.jpg"):
		gm.set_shader_parameter("tex", _photo("res://assets/ext/grass/Diffuse.jpg"))
		gm.set_shader_parameter("has_tex", 1.0)
	# town centres are greyer and more paved
	var towns = []
	for i in mini(sim.N, 48):
		var d = sim.ZD[i]
		var c = World.P(d.lo, d.la)
		towns.append(Vector4(c.x, c.y, sqrt(float(d.pop)) * 48.0, clampf(float(d.pop) * 0.9 + float(d.jobs) * 0.4, 0.25, 0.85)))
	gm.set_shader_parameter("towns", towns)
	gm.set_shader_parameter("n_towns", towns.size())
	town_list = towns
	ground_mat = gm
	g.material_override = gm
	root.add_child(g)
	var osm: Dictionary = world.osm
	# water and islands
	var lakes = SurfaceTool.new()
	lakes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var land = SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wp = []
	var wc = []
	var ip = []
	var ic = []
	var wt = []
	var it = []
	for wi in osm.water.size():
		var a = osm.water[wi]
		var pre = world.water_tris[wi] if wi < world.water_tris.size() else []
		var poly: PackedVector2Array = world._dec(a, 1, 10)
		if a[0]:
			wp.append(poly)
			wt.append(pre)
			wc.append(World.PAL.lake)
			var r = Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				r = r.expand(q)
			water_polys.append({"poly": poly, "rect": r})
		else:
			ip.append(poly)
			it.append(pre)
			ic.append(Color("#7d9163"))
	_flat_polys(lakes, wp, wc, 0.015, wt)
	_mesh(lakes, water_mat)
	marina_rng.seed = 11
	marina_sites.clear()
	marina_run = 0.0
	_shores(wp, false)
	_shores(ip, true)   # islands get beaches all round
	_marinas()
	_flat_polys(land, ip, ic, 0.02, it)
	# islands and parks: the ground shader in park mode (mown lawn, groves of tree canopy)
	park_mat = gm.duplicate()
	park_mat.set_shader_parameter("park", 1.0)
	night_mats.append(park_mat)
	_mesh(land, park_mat)
	var pp = []
	var pc = []
	for a in osm.parks:
		pp.append(world._dec(a, 1, 10))
		pc.append(Color("#6f9e57"))
	var parks = SurfaceTool.new()
	parks.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flat_polys(parks, pp, pc, 0.03)
	_mesh(parks, park_mat)


## A strip where land meets water: concrete seawalls in town, sand and pebbles elsewhere,
## so lakes don't end in a razor-sharp polygon edge.
func _shores(polys: Array, beach_only: bool) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var surf = SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly: PackedVector2Array in polys:
		if poly.size() < 3:
			continue
		var ring = poly.duplicate()
		if not ring[0].is_equal_approx(ring[-1]):
			ring.append(ring[0])
		# surf: a strip on the water side of the shore (lakes: inside the ring, islands: outside),
		# for shallow water and foam. Counter-clockwise rings have their inside on the left.
		var area = 0.0
		for i in ring.size() - 1:
			area += ring[i].x * ring[i + 1].y - ring[i + 1].x * ring[i].y
		var left = (area > 0.0) != beach_only
		_surf_run(surf, ring, left, beach_only)
		# split the ring into runs that are in town (seawall) or not (beach)
		var run = PackedVector2Array()
		var urban = not beach_only and _urban_at(ring[0]) > .45
		for q in ring:
			var u = not beach_only and _urban_at(q) > .45
			if u != urban and run.size() > 1:
				_shore_run(st, run, urban)
				run = PackedVector2Array([run[-1]])
				urban = u
			run.append(q)
		_shore_run(st, run, urban)
	_mesh(st, _mat())
	if surf_mat == null:
		surf_mat = _shader_mat(Shaders.SURF)
	if surf_runs == 0:
		return   # nothing added (no rings of this kind): committing an empty SurfaceTool returns null
	surf_runs = 0
	var sm = surf.commit()
	if sm and sm.get_surface_count() > 0:
		var mi = MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = surf_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


var surf_mat: ShaderMaterial
var surf_runs := 0

# ---------------------------------------------------------------- marinas
## Town waterfronts get small marinas: a pontoon reaching out from the seawall with
## sailing and motor boats moored along both sides (Kenney's CC0 watercraft kit).
const MARINA_MAX := 16
const MARINA_EVERY := 1.8      # map units of seawall between chances of a marina
var marina_sites: Array = []   # [shore point, direction out over the water]
var marina_run := 0.0
var marina_rng := RandomNumberGenerator.new()


func _marina_spot(a: Vector2, b: Vector2, out: Vector2) -> void:
	marina_run += a.distance_to(b)
	if marina_run < MARINA_EVERY or out == Vector2.ZERO:
		return
	marina_run = 0.0
	if marina_rng.randf() > .55:
		return
	var p = (a + b) * .5
	# the whole pontoon must be over open water, clear of other marinas
	for k in [.05, .18, .36]:
		if not in_water(p + out * k):
			return
	for ms in marina_sites:
		if ms[0].distance_to(p) < 1.0:
			return
	marina_sites.append([p, out])


func _marinas() -> void:
	if marina_sites.is_empty():
		return
	var kinds = []
	for spec in [["boat-sail-a", .12], ["boat-sail-b", .11], ["boat-speed-a", .085], ["boat-speed-b", .08], ["boat-fishing-small", .075]]:
		var mesh = KitMesh.bake("res://assets/ext/boats/%s.glb" % spec[0], {"length": spec[1], "tris": 70})
		if mesh:
			kinds.append(mesh)
	var deck = SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per: Array = []
	for k in kinds:
		per.append([])
	for ms in marina_sites:
		var p: Vector2 = ms[0]
		var out: Vector2 = ms[1]
		var side = Vector2(-out.y, out.x)
		var L = .34
		# a timber pontoon on short piles, with a walkway back to the seawall
		_box(deck, p + out * (L * .5 + .02), side, .016, L, .006, .016, Color(0.52, 0.42, 0.32))
		if kinds.is_empty():
			continue
		var t = .06
		while t < L:
			for sg in [1.0, -1.0]:
				if marina_rng.randf() < .2:
					continue   # an empty berth now and then
				var q = p + out * (t + .02) + side * sg * .04
				var yaw = atan2(out.x, out.y) + (PI if marina_rng.randf() < .5 else 0.0)
				per[marina_rng.randi() % kinds.size()].append(Transform3D(Basis(Vector3.UP, yaw), V(q, .016)))
			t += .05
	_mesh(deck, _mat())
	for ki in kinds.size():
		var xs: Array = per[ki]
		if xs.is_empty():
			continue
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[ki]
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
			mm.set_instance_color(i, Color(1, 1, 1))
		var mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = veh_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # small at any zoom; saves the shadow passes
		root.add_child(mmi)
const SURF_W := .25   # 25 m of shallows and breaking surf off each shore


## The surf strip along one shore ring. COLOR.r: town seawall (1) or beach (0) per point;
## COLOR.g: which UV.y edge is the shoreline (1: UV.y = -1).
func _surf_run(st: SurfaceTool, ring: PackedVector2Array, left: bool, beach_only: bool) -> void:
	var n = ring.size()
	if n < 3:
		return
	var sh = PackedVector2Array()
	sh.resize(n)
	for i in n:
		var d1: Vector2 = (ring[i] - ring[i - 1]).normalized() if i > 0 else (ring[1] - ring[0]).normalized()
		var d2: Vector2 = (ring[i + 1] - ring[i]).normalized() if i < n - 1 else d1
		var d: Vector2 = (d1 + d2).normalized()
		if d == Vector2.ZERO:
			d = d1
		var nm = Vector2(-d.y, d.x)
		var cosa = absf(nm.dot(Vector2(-d2.y, d2.x)))
		sh[i] = ring[i] + nm * (SURF_W / 2.0) / maxf(cosa, .35) * (1.0 if left else -1.0)
	# split into runs of town seawall and beach, the same way _shores() splits the sand and concrete
	var run = PackedVector2Array()
	var urban = not beach_only and _urban_at(ring[0]) > .45
	for i in n:
		var u = not beach_only and _urban_at(ring[i]) > .45
		if u and i > 0 and marina_sites.size() < MARINA_MAX:
			_marina_spot(ring[i - 1], ring[i], (sh[i] - ring[i]).normalized())
		if u != urban and run.size() > 1:
			ribbon(st, run, SURF_W, .0162, Color(1.0 if urban else 0.0, 1.0 if left else 0.0, 0.0), true)
			surf_runs += 1
			run = PackedVector2Array([run[-1]])
			urban = u
		run.append(sh[i])
	if run.size() > 1:
		ribbon(st, run, SURF_W, .0162, Color(1.0 if urban else 0.0, 1.0 if left else 0.0, 0.0), true)
		surf_runs += 1


func _shore_run(st: SurfaceTool, run: PackedVector2Array, urban: bool) -> void:
	if run.size() < 2:
		return
	if urban:
		ribbon(st, run, .035, .022, Color(0.62, 0.61, 0.58))     # concrete edge
		ribbon(st, run, .012, .026, Color(0.48, 0.47, 0.45))     # kerb on top
	else:
		ribbon(st, run, .12, .021, Color(0.9, 0.84, 0.68))       # sand (above island land at .02, under parks)
		ribbon(st, run, .03, .0215, Color(0.7, 0.66, 0.56))      # wet sand at the waterline


## How built-up a spot is (0 countryside .. ~0.85 downtown), the same falloff the ground shader uses.
func _urban_at(p: Vector2) -> float:
	var u = 0.0
	for t: Vector4 in town_list:
		var d = p.distance_to(Vector2(t.x, t.y))
		u = maxf(u, t.w * (1.0 - smoothstep(t.z * .35, t.z, d)))
	return u


func in_water(p: Vector2) -> bool:
	for w in water_polys:
		if w.rect.has_point(p) and Geometry2D.is_point_in_polygon(p, w.poly):
			return true
	return false


## A flat strip along a polyline (mitred joins), for roads and lines.
## uvs: UV.x = distance along the line (map units), UV.y = -1 on one edge to 1 on the other (for street lamps).
static func ribbon(st: SurfaceTool, pts: PackedVector2Array, w: float, y: float, col: Color, uvs := false) -> void:
	var n = pts.size()
	if n < 2:
		return
	var off = PackedVector2Array()
	off.resize(n)
	for i in n:
		var d1: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 else Vector2.ZERO
		var d2: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < n - 1 else Vector2.ZERO
		var d: Vector2 = (d1 + d2).normalized()
		if d == Vector2.ZERO:
			d = d1 if d1 != Vector2.ZERO else d2
		var nm = Vector2(-d.y, d.x)
		var ref: Vector2 = d2 if d2 != Vector2.ZERO else d1
		var cosa = absf(nm.dot(Vector2(-ref.y, ref.x)))
		off[i] = nm * (w / 2.0) / maxf(cosa, .35)
	st.set_color(col)
	st.set_normal(Vector3.UP)
	var run = 0.0
	for i in range(1, n):
		var a0 = V(pts[i - 1] + off[i - 1], y)
		var a1 = V(pts[i - 1] - off[i - 1], y)
		var b0 = V(pts[i] + off[i], y)
		var b1 = V(pts[i] - off[i], y)
		var run2 = run + pts[i].distance_to(pts[i - 1])
		# wound to face up (counter-clockwise seen from above), so lit materials shade them as ground
		var uv = [Vector2(run, 1), Vector2(run2, -1), Vector2(run2, 1), Vector2(run, 1), Vector2(run, -1), Vector2(run2, -1)]
		var k = 0
		for p in [a0, b1, b0, a0, a1, b1]:
			if uvs:
				st.set_uv(uv[k])
			st.add_vertex(p)
			k += 1
		run = run2


## A raised box-section beam along a polyline (for elevated lines).
static func beam(st: SurfaceTool, pts: PackedVector2Array, w: float, y: float, depth: float, col: Color) -> void:
	ribbon(st, pts, w, y, col)
	var side = col.darkened(0.35)
	st.set_color(side)
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var d = (b - a).normalized()
		var nm = Vector2(-d.y, d.x) * (w / 2.0)
		for sgn in [1.0, -1.0]:
			var o = nm * sgn
			st.set_normal(V(o.normalized()))
			for p in [V(a + o, y), V(b + o, y), V(b + o, y - depth), V(a + o, y), V(b + o, y - depth), V(a + o, y - depth)]:
				st.add_vertex(p)


func _roads() -> void:
	var roads: Array = world.osm.roads.r
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# width, colour (alpha = night glow), height (the ribbons now face up and catch sunlight, so
	# local streets are a mid grey rather than the pale tone they had when they were lit from below)
	var spec = [[.34, Color(0.30, 0.33, 0.36, 1.0), .05], [.26, Color(0.34, 0.37, 0.40, 1.0), .047], [.13, Color(0.45, 0.44, 0.42, 0.8), .044], [.06, Color(0.54, 0.53, 0.5, 0.25), .04]]
	for c in roads.size():
		for a in roads[c]:
			ribbon(st, world._dec(a, 1, 10), spec[c][0], spec[c][2], spec[c][1], true)
	_mesh(st, road_mat)
	# sidewalks along city streets, and a yellow centre line on main streets
	var sw = SurfaceTool.new()
	sw.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [2, 3]:
		for a in roads[c]:
			ribbon(sw, world._dec(a, 1, 10), spec[c][0] + (.045 if c == 2 else .03), spec[c][2] - .002, Color(0.74, 0.72, 0.68, 0.0))
	for a in roads[2]:
		ribbon(sw, world._dec(a, 1, 10), .007, spec[2][2] + .0015, Color(0.93, 0.78, 0.25, 0.0))
	_mesh(sw, road_mat)
	var rv = SurfaceTool.new()
	rv.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in world.osm.rivers:
		ribbon(rv, world._dec(a, 0, 10), .09, .018, World.PAL.river)
	_mesh(rv, water_mat)
	# lane markings on highways
	var mk = SurfaceTool.new()
	mk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [0, 1]:
		for a in roads[c]:
			ribbon(mk, world._dec(a, 1, 10), .012, .052, Color(0.95, 0.85, 0.4, 0.6))
	_mesh(mk, road_mat)


func _buildings() -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r = RandomNumberGenerator.new()
	r.seed = 11
	var lots = []   # [rect, pad] of the paved ground around apartment, office and shop buildings
	for a in world.osm.bld.b:
		var pts: PackedVector2Array = world._dec(a, 2, 100)
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var tri = Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			continue
		var hm = float(a[0])
		var h = maxf(4.0, hm) / M_PER_UNIT * H_EXAG
		if hm >= 12:
			var bb = Rect2(pts[0], Vector2.ZERO)
			for q in pts:
				bb = bb.expand(q)
			lots.append([bb, .06 if hm >= 70 else (.04 if hm >= 20 else .025)])
		var tall = hm >= 70
		var tone = r.randf()
		var wall: Color
		if tall:
			wall = TOWER_COLS[r.randi() % TOWER_COLS.size()].lerp(Color(0.85, 0.86, 0.86), tone * 0.25)
		elif hm >= 20:
			wall = MID_COLS[r.randi() % MID_COLS.size()].lerp(Color(0.9, 0.88, 0.84), tone * 0.2)
		else:
			wall = LOW_COLS[r.randi() % LOW_COLS.size()].lerp(Color(0.92, 0.9, 0.86), tone * 0.2)
		var roof: Color = wall.darkened(0.35) if tall else ROOF_COLS[r.randi() % ROOF_COLS.size()]
		# the building shader reads a per-building random number and class from UV, its roof height from UV2
		st.set_uv(Vector2(r.randf(), 1.0 if tall else (0.5 if hm >= 20 else 0.0)))
		st.set_uv2(Vector2(h, 0.0))
		_extrude(st, pts, tri, h, wall, roof)
		# rooftop machinery on bigger buildings, so the skyline isn't a set of flat boxes
		if hm >= 25:
			var c = Vector2.ZERO
			for q in pts:
				c += q
			c /= pts.size()
			var span = sqrt(absf(_area(pts)))
			var dir = (pts[1] - pts[0]).normalized()
			var side = Vector2(-dir.y, dir.x)
			st.set_uv(Vector2(r.randf(), -1.0))   # plain metal in the shader, no windows
			# stair and lift core
			_box(st, c, dir, span * .22, span * .18, minf(h * (.03 if tall else .05) + .004, .03), h, Color(0.66, 0.67, 0.68))
			if tall and r.randf() < .5:
				_box(st, c + dir * span * .22, dir, span * .15, span * .15, h * .07, h, Color(0.5, 0.52, 0.55))
			# a few air handlers and fans, kept inside the footprint
			for j in (2 if tall else 1):
				var q = c + dir * span * r.randf_range(-.32, .32) + side * span * r.randf_range(-.32, .32)
				if Geometry2D.is_point_in_polygon(q, pts):
					var u = minf(span * r.randf_range(.07, .12), .012)
					_box(st, q, dir, u * 1.6, u, minf(u * .55, .004), h, Color(0.78, 0.79, 0.8) if r.randf() < .6 else Color(0.55, 0.57, 0.58))
			# timber water tank on older mid-rises
			if not tall and hm < 60 and r.randf() < .15:
				var q2 = c - dir * span * .25
				if Geometry2D.is_point_in_polygon(q2, pts):
					_tank(st, q2, minf(span * .06, .007), h)
	_mesh(st, bld_mat, true)
	_paved_lots(lots)


## Paints a mask of sidewalks, plazas and parking around bigger buildings for the ground shader,
## so towers stand on paving instead of lawn (a texture, no extra triangles).
func _paved_lots(lots: Array) -> void:
	if lots.is_empty() or ground_mat == null:
		return
	var ext = Rect2(lots[0][0].position, Vector2.ZERO)
	for l in lots:
		ext = ext.merge(l[0].grow(l[1]))
	var px = maxf(.05, maxf(ext.size.x, ext.size.y) / 4096.0)   # map units per pixel (~7 m)
	var w = clampi(ceili(ext.size.x / px), 1, 4096)
	var hgt = clampi(ceili(ext.size.y / px), 1, 4096)
	var img = Image.create(w, hgt, false, Image.FORMAT_L8)
	for l in lots:
		var b: Rect2 = l[0].grow(l[1])
		var p0 = ((b.position - ext.position) / px).floor()
		var p1 = ((b.end - ext.position) / px).ceil()
		img.fill_rect(Rect2i(Vector2i(p0), Vector2i(p1 - p0)), Color.WHITE)
	ground_mat.set_shader_parameter("paved", ImageTexture.create_from_image(img))
	ground_mat.set_shader_parameter("paved_rect", Vector4(ext.position.x, ext.position.y, w * px, hgt * px))


## A small wooden water tank on a steel stand with a cone roof (6 sides, ~28 triangles).
func _tank(st: SurfaceTool, p: Vector2, rad: float, y0: float) -> void:
	var leg = rad * .9
	var hgt = rad * 1.6
	_box(st, p, Vector2.RIGHT, rad * 1.5, rad * 1.5, leg * .35, y0, Color(0.25, 0.24, 0.23))   # steel stand
	var n = 6
	var wood = Color(0.45, 0.33, 0.24)
	var y1 = y0 + leg
	var y2 = y1 + hgt
	for k in n:
		var a0 = TAU * k / n
		var a1 = TAU * (k + 1) / n
		var p0 = p + Vector2(cos(a0), sin(a0)) * rad
		var p1 = p + Vector2(cos(a1), sin(a1)) * rad
		var am = (a0 + a1) * .5
		st.set_color(wood)
		st.set_normal(Vector3(cos(am), 0, sin(am)))
		st.add_vertex(V(p0, y1)); st.add_vertex(V(p0, y2)); st.add_vertex(V(p1, y2))
		st.add_vertex(V(p0, y1)); st.add_vertex(V(p1, y2)); st.add_vertex(V(p1, y1))
		st.set_color(wood.darkened(.25))
		st.set_normal(Vector3(cos(am) * .6, .8, sin(am) * .6))
		st.add_vertex(V(p0, y2)); st.add_vertex(V(p, y2 + rad * .7)); st.add_vertex(V(p1, y2))


const TOWER_COLS := [Color("#7f9fb3"), Color("#5d7d8f"), Color("#9fb7c4"), Color("#3f5a6b"), Color("#b9c2c6"), Color("#8a9a8f"), Color("#c9c4b8")]
const MID_COLS := [Color("#c9b79c"), Color("#a9a39a"), Color("#d8cdb8"), Color("#9a6b55"), Color("#b8b2a8"), Color("#e0dacd")]
const LOW_COLS := [Color("#a35a43"), Color("#b86f52"), Color("#d9c7a5"), Color("#c4b59b"), Color("#e8e2d4"), Color("#8f5c4a"), Color("#d4a57c"), Color("#9aa4a6")]
const ROOF_COLS := [Color("#4a4744"), Color("#5c514a"), Color("#3e4347"), Color("#6b5a4e"), Color("#55585a")]


static func _area(pts: PackedVector2Array) -> float:
	var a = 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a * .5


static func _extrude(st: SurfaceTool, pts: PackedVector2Array, tri: PackedInt32Array, h: float, wall: Color, roof: Color, y0 := 0.0) -> void:
	var n = pts.size()
	for i in n:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % n]
		var e = q - p
		st.set_color(wall)
		st.set_normal(Vector3(e.y, 0, -e.x).normalized())
		for v in [V(p, y0), V(q, y0), V(q, y0 + h), V(p, y0), V(q, y0 + h), V(p, y0 + h)]:
			st.add_vertex(v)
	st.set_color(roof)
	st.set_normal(Vector3.UP)
	var k = 0
	while k + 2 < tri.size():
		st.add_vertex(V(pts[tri[k]], y0 + h))
		st.add_vertex(V(pts[tri[k + 1]], y0 + h))
		st.add_vertex(V(pts[tri[k + 2]], y0 + h))
		k += 3


## Trees in parks and along residential streets, in chunks so far-away ones are skipped.
func _trees() -> void:
	var r = RandomNumberGenerator.new()
	r.seed = 5
	var spots = []
	var cap = 30000
	for a in world.osm.parks:
		var poly: PackedVector2Array = world._dec(a, 1, 10)
		if poly.size() < 3:
			continue
		var bb = Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			bb = bb.expand(q)
		var area = bb.size.x * bb.size.y
		var n = clampi(int(area * 90), 1, 70)
		var tries = 0
		var got = 0
		while got < n and tries < n * 3:
			tries += 1
			var p = Vector2(r.randf_range(bb.position.x, bb.end.x), r.randf_range(bb.position.y, bb.end.y))
			if Geometry2D.is_point_in_polygon(p, poly):
				spots.append(p)
				got += 1
		if spots.size() >= cap:
			break
	# street trees: every so often along local streets, on the boulevard
	var street_cap = spots.size() + 26000
	for a in world.osm.roads.r[3]:
		var pts: PackedVector2Array = world._dec(a, 1, 10)
		var run = r.randf() * .4
		for i in range(1, pts.size()):
			var seg: Vector2 = pts[i] - pts[i - 1]
			var L = seg.length()
			if L < .01:
				continue
			var d = seg / L
			var side = Vector2(-d.y, d.x) * .075
			while run < L:
				spots.append(pts[i - 1] + d * run + side * (1.0 if r.randf() < .5 else -1.0))
				run += r.randf_range(.35, .7)
			run -= L
			if spots.size() >= street_cap:
				break
		if spots.size() >= street_cap:
			break
	# tree models: Kenney's CC0 nature kit (a broadleaf and a pine) when the build fetched it,
	# otherwise our own trunk and two-part crown
	var kinds = []
	var oak = KitMesh.bake("res://assets/ext/nature/tree_oak.glb", {"height": .1, "trunk": true})
	var pine = KitMesh.bake("res://assets/ext/nature/tree_pineRoundA.glb", {"height": .11, "trunk": true})
	if oak and pine:
		var mo = _shader_mat(Shaders.TREE)
		mo.set_shader_parameter("conifer", 0.0)
		var mp = _shader_mat(Shaders.TREE)
		mp.set_shader_parameter("conifer", 1.0)
		kinds = [{"mesh": oak, "mat": mo, "share": .78}, {"mesh": pine, "mat": mp, "share": 1.0}]
	else:
		kinds = [{"mesh": _builtin_tree(), "mat": _shader_mat(Shaders.TREE), "share": 1.0}]
	tree_mats = []
	for kd in kinds:
		tree_mats.append(kd.mat)
	tree_mat = kinds[0].mat
	var kit = kinds.size() > 1
	# chunk the trees into a grid so each chunk can be culled on its own
	var chunks = {}
	for p in spots:
		var key = Vector2i(int(floor(p.x / 40.0)), int(floor(p.y / 40.0)))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(p)
	var greens = [Color(0.36, 0.55, 0.30), Color(0.47, 0.62, 0.30), Color(0.30, 0.48, 0.28), Color(0.55, 0.64, 0.34), Color(0.40, 0.58, 0.38)]
	for key in chunks:
		var list: Array = chunks[key]
		# visibility range is measured from the node's origin, so put each chunk at its centre
		var centre = Vector2((key.x + .5) * 40.0, (key.y + .5) * 40.0)
		var per_kind = []
		for kd in kinds:
			per_kind.append([])
		for p in list:
			var roll = r.randf()
			var ki = 0
			while ki < kinds.size() - 1 and roll > kinds[ki].share:
				ki += 1
			per_kind[ki].append(p)
		for ki in kinds.size():
			var pts: Array = per_kind[ki]
			if pts.is_empty():
				continue
			var mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = kinds[ki].mesh
			mm.instance_count = pts.size()
			for i in pts.size():
				var sc = r.randf_range(0.7, 1.4)
				var b = Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(0.9, 1.3), sc))
				mm.set_instance_transform(i, Transform3D(b, V(pts[i] - centre, 0.03)))
				var leaf: Color = greens[r.randi() % greens.size()].lerp(Color(0.6, 0.66, 0.4), r.randf() * .3)
				if kit and ki == 1:
					leaf = leaf.darkened(0.35)   # pines are darker
				mm.set_instance_color(i, leaf)
			var mmi = MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = kinds[ki].mat
			mmi.position = V(centre)
			mmi.visibility_range_end = 110.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(mmi)
			tree_nodes.append(mmi)


func _builtin_tree() -> Mesh:
	var tm = SurfaceTool.new()
	tm.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(tm, Vector2.ZERO, Vector2.RIGHT, .008, .008, .03, 0.0, Color(0.42, 0.33, 0.26))
	var crown = SphereMesh.new()
	crown.radius = 0.034
	crown.height = 0.058
	crown.radial_segments = 7
	crown.rings = 4
	var cm = crown.get_mesh_arrays()
	var cols = PackedColorArray()
	cols.resize(cm[Mesh.ARRAY_VERTEX].size())
	cols.fill(Color(1, 1, 1))
	cm[Mesh.ARRAY_COLOR] = cols
	var am = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cm)
	tm.append_from(am, 0, Transform3D(Basis(), Vector3(0, .052, 0)))
	tm.append_from(am, 0, Transform3D(Basis().scaled(Vector3(.7, .7, .7)), Vector3(.012, .078, .006)))
	tm.generate_normals()
	return tm.commit()


var tree_mats: Array = []
var tree_nodes = []
var tree_mat: ShaderMaterial


## Ontario seasons from the calendar: snow that stays from December to March,
## fall colours in October, bare trees until May. 0..1 each.
func season() -> Dictionary:
	var d = float(sim.st.clock.day) if sim and sim.st.has("clock") else 190.0
	var cover = maxf(smoothstep(338.0, 356.0, d), 1.0 - smoothstep(62.0, 84.0, d))
	var autumn = smoothstep(262.0, 284.0, d) * (1.0 - smoothstep(300.0, 316.0, d))
	var bare = maxf(smoothstep(300.0, 318.0, d), 1.0 - smoothstep(110.0, 135.0, d))
	return {"cover": cover, "autumn": autumn, "bare": bare}


# ---------------------------------------------------------------- simulation layers
const LINE_Y := {"subway": .07, "lrt": .42, "go": .30, "up": .34, "brt": .065, "streetcar": .06, "hsr": .55}
const ELEV_Y := .48


func _line_y(l: Dictionary) -> float:
	if sim and sim.has_method("line_draw_type") and sim.line_draw_type(l) == "elev":
		return ELEV_Y
	return float(LINE_Y.get(l.kind, .2))


const LINE_W3 := {"subway": .2, "lrt": .16, "go": .15, "up": .13, "brt": .13, "streetcar": .09, "hsr": .18}
const RAIL := ["subway", "lrt", "go", "up", "hsr"]


## Rebuild transit lines, trains, cranes and labels from the current year.
func refresh() -> void:
	if not built:
		return
	for c in transit_root.get_children():
		c.queue_free()
	for c in label_root.get_children():
		c.queue_free()
	cranes = []
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ghost = SurfaceTool.new()
	ghost.begin(Mesh.PRIMITIVE_TRIANGLES)
	var props = SurfaceTool.new()
	props.begin(Mesh.PRIMITIVE_TRIANGLES)
	var followed_name = ""
	if follow >= 0 and follow < trains.size():
		followed_name = trains[follow].name
	var new_trains = []
	var crane_r = RandomNumberGenerator.new()
	crane_r.seed = 3
	for l in sim.LINES:
		if l.kind == "bus":
			continue
		var s: String = world.line_status(l)
		if s == "cancelled" or s == "proposed":
			continue
		var pts = PackedVector2Array()
		for q in l.pts:
			pts.append(World.P(q[0], q[1]))
		var y: float = _line_y(l)
		var w: float = LINE_W3.get(l.kind, .16)
		var col = Color(l.color)
		if s == "open":
			if y > .2:
				beam(st, pts, w, y, .05, col)
				for i in pts.size():
					_pylon(props, pts[i], y - .05)
					if i > 0:
						var seg = pts[i] - pts[i - 1]
						var nseg = int(seg.length() / 1.6)
						for k in nseg:
							_pylon(props, pts[i - 1] + seg * (k + 1) / float(nseg + 1), y - .05)
			else:
				ribbon(st, pts, w, y, col)
			if l.kind in RAIL:
				_add_trains(new_trains, l, pts, y, col)
			if l.kind == "subway" or l.kind == "lrt" or l.kind == "go":
				for p in pts:
					_station(props, p, y, col)
		else:
			ribbon(ghost, pts, w, maxf(y, .07), col)
			# cranes over the busiest building sites
			for i in range(0, pts.size(), 2):
				_crane(V(pts[i]) + Vector3(crane_r.randf_range(-.3, .3), 0, crane_r.randf_range(-.3, .3)), crane_r.randf() * TAU)
	_mesh(st, line_mat, true, transit_root)
	_mesh(ghost, ghost_mat, false, transit_root)
	_mesh(props, _mat(), true, transit_root)
	_set_trains(new_trains)
	follow = -1
	if followed_name != "":
		for k in trains.size():
			if trains[k].name == followed_name:
				follow = k
				break
	for i in sim.N:
		var d = sim.ZD[i]
		var lb = Label3D.new()
		lb.text = sim.zname(i)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.pixel_size = 0.0011
		lb.font_size = 26
		lb.outline_size = 10
		lb.modulate = Color(1, 1, 1)
		lb.outline_modulate = Color(0.05, 0.08, 0.12, .8)
		lb.position = V(World.P(d.lo, d.la), 4.0)
		lb.set_meta("prio", 30)
		lb.no_depth_test = true
		label_root.add_child(lb)
	refresh_overlay()
	if citizens:
		citizens.set_rails()


func _pylon(st: SurfaceTool, p: Vector2, y: float) -> void:
	var c = Color("#b7bcc0")
	var r = .035
	st.set_color(c)
	for k in 4:
		var a = Vector2(r, 0).rotated(k * PI / 2)
		var b = Vector2(r, 0).rotated((k + 1) * PI / 2)
		st.set_normal(V((a + b).normalized()))
		for v in [V(p + a, 0), V(p + b, y), V(p + b, 0), V(p + a, 0), V(p + a, y), V(p + b, y)]:
			st.add_vertex(v)


func _station(st: SurfaceTool, p: Vector2, y: float, col: Color) -> void:
	# a platform box with a canopy in the line's colour
	var hx = .16
	var hz = .16
	var top = y + .05
	var pts = PackedVector2Array([p + Vector2(-hx, -hz), p + Vector2(hx, -hz), p + Vector2(hx, hz), p + Vector2(-hx, hz)])
	_extrude(st, pts, PackedInt32Array([0, 1, 2, 0, 2, 3]), top - maxf(0, y - .02), Color("#e9ecef"), col, maxf(0, y - .02))


func _crane(p: Vector3, ang: float) -> void:
	var node = Node3D.new()
	node.position = p
	var yel = _mat(Color("#f2b632"), false)
	var mast = MeshInstance3D.new()
	var mb = BoxMesh.new()
	mb.size = Vector3(.04, 1.1, .04)
	mast.mesh = mb
	mast.material_override = yel
	mast.position.y = .55
	node.add_child(mast)
	var jib = Node3D.new()
	jib.position.y = 1.08
	jib.rotation.y = ang
	var jm = MeshInstance3D.new()
	var jb = BoxMesh.new()
	jb.size = Vector3(.85, .035, .035)
	jm.mesh = jb
	jm.material_override = yel
	jm.position.x = .25
	jib.add_child(jm)
	var lamp = MeshInstance3D.new()
	var lm = SphereMesh.new()
	lm.radius = .02
	lm.height = .04
	lamp.mesh = lm
	lamp.material_override = _glow_mat(Color(1, .15, .1), 4.0)
	lamp.position = Vector3(.67, .03, 0)
	jib.add_child(lamp)
	node.add_child(jib)
	transit_root.add_child(node)
	cranes.append(jib)


# ---------------------------------------------------------------- trains
func _add_trains(out: Array, l: Dictionary, pts: PackedVector2Array, y: float, _col: Color) -> void:
	var p3 = PackedVector3Array()
	for p in pts:
		p3.append(V(p, y + .045))
	var L = 0.0
	for i in range(1, p3.size()):
		L += p3[i - 1].distance_to(p3[i])
	if L < .5:
		return
	var vis: Dictionary = sim.line_vis(l) if sim and sim.has_method("line_vis") else {"trains": 1.0, "cars": 1.0}
	var cap := 10 if float(vis.trains) > 1.01 else 6
	var n = clampi(int(L / 18.0 * float(vis.trains)), 1, cap)
	var kmh: float = {"subway": 60.0, "lrt": 40.0, "go": 90.0, "up": 80.0, "hsr": 220.0}.get(l.kind, 60.0)
	var ncar: int = maxi(2, roundi(float({"subway": 6, "lrt": 3, "go": 10, "up": 3, "hsr": 8}.get(l.kind, 4)) * float(vis.cars)))
	for k in n:
		out.append({"pts": p3, "len": L, "u": float(k) / n * 2.0, "speed": kmh, "name": l.name, "kind": l.kind, "cars": ncar, "col": Color(l.color), "gap": float(TRAIN_MODELS.get(l.kind, TRAIN_MODELS.subway)[2]) + .008})


## Kenney's CC0 train kit: [head car, middle car, length per car] for each kind of line.
const TRAIN_MODELS := {
	"subway": ["train-electric-subway-a", "train-electric-subway-b", .16],
	"lrt": ["train-tram-modern", "train-tram-modern", .14],
	"streetcar": ["train-tram-classic", "train-tram-classic", .12],
	"go": ["train-electric-double-a", "train-electric-double-b", .19],
	"up": ["train-electric-city-a", "train-electric-city-b", .16],
	"hsr": ["train-electric-bullet-a", "train-electric-bullet-b", .18],
}
var train_mms: Array = []   # [MultiMesh], one per model in use


func _train_mesh(kind: String, head: bool) -> Mesh:
	var spec: Array = TRAIN_MODELS.get(kind, TRAIN_MODELS.subway)
	var m = KitMesh.bake("res://assets/ext/trains/%s.glb" % spec[0 if head else 1], {"length": spec[2], "lamps": true, "tris": 400})
	return m if m else VehicleMeshes.train_car()


func _set_trains(list: Array) -> void:
	trains = list
	for mi in train_mms:
		mi.queue_free()
	train_mms = []
	train_mmi = null
	train_mm = null
	# one MultiMesh per model (head and middle cars of each kind of line)
	var groups = {}
	for t in trains:
		for j in int(t.cars):
			var key = "%s|%d" % [t.kind, 1 if j == 0 else 0]
			groups[key] = int(groups.get(key, 0)) + 1
	var mms = {}
	for key in groups:
		var parts = key.split("|")
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _train_mesh(parts[0], parts[1] == "1")
		mm.instance_count = groups[key]
		var mi = MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = veh_mat
		transit_root.add_child(mi)
		train_mms.append(mi)
		mms[key] = {"mm": mm, "n": 0}
	for t in trains:
		t.slots = []
		for j in int(t.cars):
			var g = mms["%s|%d" % [t.kind, 1 if j == 0 else 0]]
			var k: int = g.n
			g.n += 1
			t.slots.append([g.mm, k])
			# the model keeps its own livery, tinted with the line's colour
			var body: Color = Color(1, 1, 1).lerp(t.col, 0.3 if j % 2 == 0 else 0.22)
			g.mm.set_instance_color(k, body)
			g.mm.set_instance_custom_data(k, Color(1.0, 0.9, 0.7, 0.6) if j == 0 else Color(0, 0, 0, 0))
	if train_mms.size():
		train_mmi = train_mms[0]
		train_mm = train_mmi.multimesh


## Position along a polyline ping-ponging end to end; returns [pos, dir].
static func _along(pts: PackedVector3Array, L: float, u: float) -> Array:
	var f = fposmod(u, 2.0)
	var back = f > 1
	if back:
		f = 2 - f
	var d = f * L
	for i in range(1, pts.size()):
		var s = pts[i - 1].distance_to(pts[i])
		if d <= s or i == pts.size() - 1:
			var t = clampf(d / maxf(s, 1e-6), 0, 1)
			var dir = (pts[i] - pts[i - 1]).normalized() * (-1.0 if back else 1.0)
			return [pts[i - 1].lerp(pts[i], t), dir]
		d -= s
	return [pts[0], Vector3.RIGHT]


func train_pos(k: int) -> Vector3:
	var t = trains[k]
	var u: float = t.u + ct * (t.speed * SPU) / t.len
	return _along(t.pts, t.len, u)[0]


func _update_trains() -> void:
	if not train_mm:
		return
	for t in trains:
		var u: float = t.u + ct * (t.speed * SPU) / t.len
		var back = fposmod(u, 2.0) > 1.0
		for j in int(t.cars):
			# cars trail behind the head in the direction of travel
			var uj = u - (j * t.gap / t.len) * (1.0 if not back else 1.0)
			var r = _along(t.pts, t.len, uj)
			var dir: Vector3 = r[1]
			var b = Basis.looking_at(dir, Vector3.UP) if dir.length() > .1 else Basis()
			var slot: Array = t.slots[j]
			slot[0].set_instance_transform(slot[1], Transform3D(b, r[0]))


# ---------------------------------------------------------------- traffic
const CAR_COLS := [Color("#d8dde2"), Color("#2b2f33"), Color("#8f969c"), Color("#b3262b"), Color("#1f4f8f"), Color("#e8e4d8"), Color("#4d5f4a"), Color("#c9a227")]


# ---------------------------------------------------------------- growth
func _growth_setup() -> void:
	var r = RandomNumberGenerator.new()
	r.seed = 2026
	grow_sites = []
	grow_shown = []
	grow_slots = []
	var total = 0
	for i in sim.N:
		var d = sim.ZD[i]
		var c = World.P(d.lo, d.la)
		var rad = sqrt(float(d.pop)) * 42.0 * .55
		var near = []
		for s in stations:
			if s.p.distance_to(c) < rad:
				near.append(s.p)
		var sites = []
		var tries = 0
		while sites.size() < GROW_MAX and tries < GROW_MAX * 6:
			tries += 1
			var p: Vector2
			var tall = 0.0
			if near.size() and r.randf() < .6:
				var s: Vector2 = near[r.randi() % near.size()]
				p = s + Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * 1.4
				tall = 1.0 - p.distance_to(s) / 2.0
			else:
				var ang = r.randf() * TAU
				p = c + Vector2(cos(ang), sin(ang)) * sqrt(r.randf()) * rad
			if in_water(p):
				continue
			sites.append({"p": p, "tall": clampf(tall, 0, 1), "rot": r.randf() * PI, "w": r.randf_range(.07, .16), "dd": r.randf_range(.07, .14), "rnd": r.randf()})
		grow_slots.append(total)
		total += sites.size()
		grow_sites.append(sites)
		grow_shown.append(0)
	grow_mm = MultiMesh.new()
	grow_mm.transform_format = MultiMesh.TRANSFORM_3D
	grow_mm.use_colors = true
	var bm = BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	grow_mm.mesh = bm
	grow_mm.instance_count = total
	for i in total:
		grow_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0, -10, 0)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = grow_mm
	mmi.material_override = bld_mat
	root.add_child(mmi)


func _site_xf(i: int, k: int, rise: float) -> Transform3D:
	var s = grow_sites[i][k]
	var open_rt = 0.0
	var hm = lerpf(18.0, 55.0, s.rnd) + 160.0 * s.tall * s.tall * (0.5 + s.rnd)
	var h = hm / M_PER_UNIT * H_EXAG * maxf(rise, 0.001)
	var b = Basis(Vector3.UP, s.rot).scaled(Vector3(s.w, h, s.dd))
	return Transform3D(b, V(s.p, h / 2.0 + open_rt))


## Raise new towers where people have moved in since 2026.
func growth_update(animate: bool) -> void:
	if not built:
		return
	for i in sim.N:
		var gain: float = sim.st.z[i].pop - float(sim.ZD[i].pop)
		var want = clampi(int(gain * 90.0), 0, grow_sites[i].size())
		var have: int = grow_shown[i]
		while have < want:
			var idx: int = grow_slots[i] + have
			var s = grow_sites[i][have]
			var col = Color(0.70, 0.78, 0.86).lerp(Color(0.86, 0.84, 0.80), s.rnd) if s.tall > .3 else Color(0.88, 0.82, 0.72).lerp(Color(0.76, 0.62, 0.52), s.rnd)
			grow_mm.set_instance_color(idx, col)
			if animate:
				rising.append({"i": i, "k": have, "idx": idx, "t": -randf() * 1.5})
			else:
				grow_mm.set_instance_transform(idx, _site_xf(i, have, 1.0))
			have += 1
		grow_shown[i] = have


# ---------------------------------------------------------------- overlays and draft
## Coloured discs on the ground showing the map metric, with a value label.
func refresh_overlay() -> void:
	if not built:
		return
	for c in overlay_root.get_children():
		c.queue_free()
	if not metric_on:
		return
	for i in sim.N:
		var d = sim.ZD[i]
		var met: Dictionary = world.zone_metric(i)
		var col = UI.scale(met.t)
		var disc = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		var rad = sqrt(float(sim.st.z[i].pop)) * 42.0
		cm.top_radius = rad
		cm.bottom_radius = rad
		cm.height = .02
		cm.radial_segments = 48
		disc.mesh = cm
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(col.r, col.g, col.b, .22 if i != world.sel_zone else .4)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = false
		disc.material_override = m
		disc.position = V(World.P(d.lo, d.la), .12)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		overlay_root.add_child(disc)
		var lb = Label3D.new()
		lb.text = met.label
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.pixel_size = 0.0009
		lb.font_size = 22
		lb.outline_size = 8
		lb.modulate = col.lightened(.35)
		lb.outline_modulate = Color(0.05, 0.08, 0.12, .85)
		# same spot as the area's name, drawn just under it (an offset in pixels, so it never overlaps)
		lb.position = V(World.P(d.lo, d.la), 4.0)
		lb.offset = Vector2(0, -52)
		lb.set_meta("prio", 29)
		lb.no_depth_test = true
		overlay_root.add_child(lb)


func set_draft(d) -> void:
	if not built:
		return
	for c in draft_root.get_children():
		c.queue_free()
	if d == null or d.pts.is_empty():
		return
	var col = Color(d.color)
	var pts = PackedVector2Array()
	for q in d.pts:
		pts.append(World.P(q[0], q[1]))
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if pts.size() > 1:
		ribbon(st, pts, .3, .5, Color(1, 1, 1))
		ribbon(st, pts, .2, .52, col)
	var mi = _mesh(st, line_mat, false, draft_root)
	mi.material_override = _glow_mat(col, 1.5)
	for k in pts.size():
		var puck = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = .22 if k == 0 or k == pts.size() - 1 else .16
		cm.bottom_radius = cm.top_radius
		cm.height = .06
		puck.mesh = cm
		puck.material_override = _glow_mat(col.lightened(.3), 2.0)
		puck.position = V(pts[k], .52)
		draft_root.add_child(puck)
	if d.get("fc"):
		for i in d.fc.zones.slice(0, 6):
			var dv: float = d.fc.share[i] * 100
			var lb = Label3D.new()
			lb.text = "%s%s pts transit" % ["+" if dv >= 0 else "", JS.fixed_str(dv, 1)]
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.fixed_size = true
			lb.pixel_size = 0.001
			lb.font_size = 24
			lb.outline_size = 8
			lb.modulate = Color("#8fd0ff")
			lb.outline_modulate = Color(0, 0, 0, .8)
			lb.no_depth_test = true
			lb.position = V(World.P(sim.ZD[i].lo, sim.ZD[i].la), 1.8)
			draft_root.add_child(lb)


## A clicked ground point for the line tool, snapped to a real station nearby.
func snap(w: Vector2) -> Dictionary:
	var lim = clampf(dist * .02, .15, 1.5)
	var best = null
	var bd = lim
	for s in stations:
		var d = s.p.distance_to(w)
		if d < bd:
			bd = d
			best = s
	if best:
		return {"ll": World.to_lonlat(best.p), "n": best.n}
	return {"ll": World.to_lonlat(w), "n": ""}


# ---------------------------------------------------------------- fun
## Ribbon cutting: fly to the new line and set off fireworks along it.
func celebrate_line(l: Dictionary) -> void:
	if not built or l.is_empty():
		return
	var pts = PackedVector2Array()
	for q in l.pts:
		pts.append(World.P(q[0], q[1]))
	if pts.is_empty():
		return
	var mid: Vector2 = pts[int(pts.size() / 2)]
	follow = -1
	t_target = V(mid)
	t_dist = 28.0
	var col = Color(l.color)
	for k in 10:
		var p: Vector2 = pts[randi() % pts.size()]
		var tw = create_tween()
		tw.tween_interval(0.25 + k * 0.32)
		tw.tween_callback(firework.bind(V(p, randf_range(2.5, 4.5)), [col.lightened(.3), Color(1, .85, .3), Color(1, 1, 1), Color(.4, .8, 1), Color(1, .4, .6)][k % 5]))


func firework(at: Vector3, col: Color) -> void:
	var p = GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 160
	p.lifetime = 1.8
	var pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, -1.2, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.2
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var grad = Gradient.new()
	grad.set_color(0, Color(col.r * 3, col.g * 3, col.b * 3, 1))
	grad.set_color(1, Color(col.r, col.g, col.b, 0))
	var gt = GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var sm = SphereMesh.new()
	sm.radius = .03
	sm.height = .06
	sm.radial_segments = 6
	sm.rings = 3
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.material = m
	p.draw_pass_1 = sm
	p.position = at
	fx_root.add_child(p)
	p.emitting = true
	# a flash of light at the burst
	var light = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 6.0
	light.omni_range = 5.0
	light.position = at
	fx_root.add_child(light)
	var tw = create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.8)
	tw.tween_callback(light.queue_free)
	var tw2 = create_tween()
	tw2.tween_interval(3.0)
	tw2.tween_callback(p.queue_free)


## A resident's speech bubble over their neighbourhood.
func say(zone: int, text: String) -> void:
	if not built or zone < 0 or zone >= sim.N:
		return
	var d = sim.ZD[zone]
	var lb = Label3D.new()
	lb.text = text
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.pixel_size = 0.0009
	lb.font_size = 24
	lb.outline_size = 10
	lb.width = 420
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.modulate = Color(1, 1, 1, 0)
	lb.outline_modulate = Color(0.08, 0.12, 0.18, 0)
	lb.no_depth_test = true
	var base = V(World.P(d.lo, d.la) + Vector2(randf_range(-2, 2), randf_range(-2, 2)), 3.2)
	lb.position = base
	fx_root.add_child(lb)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "modulate:a", 1.0, .4)
	tw.tween_property(lb, "outline_modulate:a", .9, .4)
	tw.tween_property(lb, "position", base + Vector3(0, 1.2, 0), 7.0)
	tw.chain().tween_property(lb, "modulate:a", 0.0, .8)
	tw.tween_property(lb, "outline_modulate:a", 0.0, .8)
	tw.chain().tween_callback(lb.queue_free)


# ---------------------------------------------------------------- camera
func focus(p: Vector2, d: float) -> void:
	follow = -1
	follow_p = -1
	t_target = V(p)
	t_dist = d


func follow_next() -> void:
	if trains.is_empty():
		return
	follow = (follow + 1) % trains.size()
	t_dist = minf(t_dist, 5.0)
	train_followed.emit(trains[follow].name)


func stop_follow() -> void:
	follow = -1
	follow_p = -1
	train_followed.emit("")


func _process(delta: float) -> void:
	if not built or not is_visible_in_tree():
		return
	t_anim += delta
	ct += delta * clock_mul
	if daynight:
		tod = fposmod(tod0 + ct * 24.0 / DAY_SECONDS, 24.0)
	else:
		tod0 = fposmod(tod - ct * 24.0 / DAY_SECONDS, 24.0)
	_apply_daylight()
	_update_trains()
	_update_plane()
	citizens.update(delta, target, dist)
	_rider_t -= delta
	if _rider_t <= 0:
		_rider_t = 1.0
		_update_rider_labels()
	street.update(delta, target, dist)
	_update_weather(delta)
	declutter.update(delta, root, cam, float(vp.size.y))
	for sp in spinners:
		sp.rotate_object_local(Vector3.UP, delta * .15)
	for j in cranes:
		j.rotation.y += delta * .25
	if rising.size():
		var keep = []
		for r in rising:
			r.t += delta / 2.5
			var k = clampf(r.t, 0, 1)
			var e = 1.0 - pow(1.0 - k, 3.0)
			grow_mm.set_instance_transform(r.idx, _site_xf(r.i, r.k, maxf(e, 0.001)) if r.t > 0 else Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0, -10, 0)))
			if r.t < 1:
				keep.append(r)
		rising = keep
	if follow >= 0 and follow < trains.size():
		t_target = train_pos(follow)
	elif follow_p >= 0:
		t_target = citizens.pos_of(follow_p)
	# keyboard pan and rotate
	if has_focus():
		var mv = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if Input.is_key_pressed(KEY_A): mv.x -= 1
		if Input.is_key_pressed(KEY_D): mv.x += 1
		if Input.is_key_pressed(KEY_W): mv.y -= 1
		if Input.is_key_pressed(KEY_S): mv.y += 1
		if mv != Vector2.ZERO:
			follow = -1
			var f = Vector3(sin(yaw), 0, cos(yaw))
			var rt = Vector3(cos(yaw), 0, -sin(yaw))
			t_target += (rt * mv.x + f * mv.y) * t_dist * delta * .8
		if Input.is_key_pressed(KEY_Q): t_yaw += delta * 1.4
		if Input.is_key_pressed(KEY_E): t_yaw -= delta * 1.4
	var k2 = minf(1, delta * 6)
	target = target.lerp(t_target, k2)
	dist = lerpf(dist, t_dist, k2)
	yaw = lerp_angle(yaw, t_yaw, k2)
	_place_cam()


func _place_cam() -> void:
	# tilt down toward the horizon as you zoom in, like a city builder
	var p = pitch if dist > 60 else lerpf(deg_to_rad(28), pitch, clampf(dist / 60.0, 0, 1))
	var off = Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	cam.position = target + off
	cam.look_at(target, Vector3.UP)
	_tilt_shift()
	sun.directional_shadow_max_distance = clampf(dist * 3, 12, 140)
	if label_root:
		label_root.visible = dist > 18
	if overlay_root:
		overlay_root.visible = dist > 30


func _ground_at(sp: Vector2) -> Vector3:
	var o = cam.project_ray_origin(sp)
	var d = cam.project_ray_normal(sp)
	if absf(d.y) < 1e-4:
		return target
	var t = -o.y / d.y
	return o + d * t


func zone_at(w: Vector2) -> int:
	var best = -1
	var bd = 1e18
	for i in sim.N:
		var c = World.P(sim.ZD[i].lo, sim.ZD[i].la)
		var d = w.distance_to(c)
		var r: float = maxf(sqrt(float(sim.st.z[i].pop)) * 42.0, 3.0)
		if d < r and d < bd:
			bd = d
			best = i
	return best


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			t_dist = clampf(t_dist / 1.15, 0.3, 1400)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			t_dist = clampf(t_dist * 1.15, 0.3, 1400)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			if e.pressed:
				dragging = 1
				down_pos = e.position
			else:
				dragging = 0
				if e.position.distance_to(down_pos) < 4:
					_click(e.position)
			accept_event()
		elif e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			grab_focus()
			dragging = 2 if e.pressed else 0
			accept_event()
	elif e is InputEventMouseMotion:
		if dragging == 1:
			if e.relative.length() > 0:
				follow = -1
			var a = _ground_at(e.position - e.relative)
			var b = _ground_at(e.position)
			t_target -= b - a
			target -= b - a
		elif dragging == 2:
			t_yaw -= e.relative.x * .006
			yaw = t_yaw
			pitch = clampf(pitch + e.relative.y * .004, deg_to_rad(14), deg_to_rad(88))
		else:
			var g = _ground_at(e.position)
			var z = zone_at(Vector2(g.x, g.z))
			if z != hover_zone:
				hover_zone = z
				zone_hovered.emit(z)
	elif e is InputEventMagnifyGesture:
		t_dist = clampf(t_dist / e.factor, 0.3, 1400)
	elif e is InputEventPanGesture:
		t_yaw -= e.delta.x * .03
		pitch = clampf(pitch + e.delta.y * .02, deg_to_rad(14), deg_to_rad(88))


## Click a person, car or boat to follow them; a train to ride along; otherwise pick the place.
func _click(sp: Vector2) -> void:
	if dist < 60:
		var who = citizens.pick(cam, sp)
		if who >= 0:
			follow_citizen(who)
			return
	var best = -1
	var bd = 22.0
	for k in trains.size():
		var p = train_pos(k)
		if cam.is_position_behind(p):
			continue
		var d = cam.unproject_position(p).distance_to(sp)
		if d < bd:
			bd = d
			best = k
	if best >= 0:
		follow_p = -1
		follow = best
		t_dist = minf(t_dist, 5.0)
		train_followed.emit(trains[best].name)
		return
	if follow >= 0:
		stop_follow()
	var g = _ground_at(sp)
	var w = Vector2(g.x, g.z)
	ground_clicked.emit(w, sp)
	zone_clicked.emit(zone_at(w))


# ---------------------------------------------------------------- weather
func _weather_setup() -> void:
	wx = GPUParticles3D.new()
	wx.amount = 6000
	wx.lifetime = 1.6
	wx.visibility_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	wx_pm = ParticleProcessMaterial.new()
	wx_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	wx_pm.direction = Vector3(0, -1, 0)
	wx_pm.spread = 4.0
	wx.process_material = wx_pm
	wx.emitting = false
	root.add_child(wx)


## Rain, snow or clear skies; it passes after a while.
func set_weather(kind: String, seconds := 40.0) -> void:
	weather = kind
	weather_t = seconds
	if kind == "clear":
		wx.emitting = false
		return
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var qm = QuadMesh.new()
	if kind == "snow":
		m.albedo_color = Color(1, 1, 1, .9)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qm.size = Vector2(1, 1)
		wx_pm.spread = 25.0
	else:
		m.albedo_color = Color(.75, .82, .9, .45)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		qm.size = Vector2(.15, 1.6)
		wx_pm.spread = 3.0
	qm.material = m
	wx.draw_pass_1 = qm
	wx.emitting = true


func _update_weather(delta: float) -> void:
	if weather != "clear":
		weather_t -= delta
		if weather_t <= 0:
			set_weather("clear")
	var w_on = 1.0 if weather != "clear" else 0.0
	var snow = 1.0 if weather == "snow" else 0.0
	# light haze that thins as you zoom out, so the whole region stays readable
	var haze = 0.08 / (dist * 1.3 + 80.0)
	env.fog_density = lerpf(env.fog_density, haze + w_on * 0.004, minf(1.0, delta * 2.0))
	var sea = season()
	ground_snow = lerpf(ground_snow, maxf(snow * .85, sea.cover * .75), delta * .3)
	ground_mat.set_shader_parameter("snow", ground_snow)
	bld_mat.set_shader_parameter("snow", ground_snow)
	road_mat.set_shader_parameter("snow", ground_snow * .8)
	# Rain leaves a glossy film on asphalt; roads dry gradually after a shower.
	road_wet = move_toward(road_wet, 1.0 if weather == "rain" else 0.0, delta * .22)
	road_mat.set_shader_parameter("wet", road_wet)
	for gmat in [ground_mat, park_mat]:
		if gmat == null:
			continue
		gmat.set_shader_parameter("autumn", sea.autumn)
		gmat.set_shader_parameter("bare", sea.bare)
		gmat.set_shader_parameter("snow", ground_snow)
	for tm in tree_mats:
		tm.set_shader_parameter("autumn", sea.autumn)
		tm.set_shader_parameter("bare", sea.bare)
		tm.set_shader_parameter("snow", ground_snow)
	if wx.emitting:
		var sz = clampf(dist, 1.0, 120.0)
		wx.position = target + Vector3(0, sz * .9, 0)
		wx_pm.emission_box_extents = Vector3(sz * 1.2, sz * .2, sz * 1.2)
		var fall = sz * (0.45 if weather == "snow" else 1.6)
		wx_pm.initial_velocity_min = fall
		wx_pm.initial_velocity_max = fall * 1.2
		wx_pm.scale_min = sz * (0.006 if weather == "snow" else 0.012)
		wx_pm.scale_max = wx_pm.scale_min * 1.6
		wx_pm.gravity = Vector3(sz * .05 * sin(t_anim * .3), 0, 0)


# ---------------------------------------------------------------- landmarks
const LANDMARK_SPOTS := {"hall": Vector2(-79.381, 43.6455), "tower": Vector2(-79.370, 43.6405), "wheel": Vector2(-79.352, 43.6375), "arena": Vector2(-79.414, 43.6370), "dome": Vector2(-79.395, 43.6720), "spire": Vector2(-79.383, 43.6560)}


## A landmark the region earned (built with a rising animation if animate).
func add_landmark(kind: String, animate := true) -> void:
	if not built or landmarks_built.has(kind):
		return
	var spots: Dictionary = LANDMARK_SPOTS
	if Region.data().has("landmarks"):  # region.json "landmarks": {kind: [lon, lat]}
		spots = {}
		for k in Region.data().landmarks:
			spots[k] = Vector2(Region.data().landmarks[k][0], Region.data().landmarks[k][1])
	var ll: Vector2 = spots.get(kind, spots.values()[0] if spots.size() else Vector2(-79.38, 43.65))
	var p = World.P(ll.x, ll.y)
	var node = Node3D.new()
	node.position = V(p)
	match kind:
		"hall":
			# a glass transit hall with a glowing roof
			var b = MeshInstance3D.new()
			var bm = BoxMesh.new()
			bm.size = Vector3(.9, .28, .45)
			b.mesh = bm
			var gm = StandardMaterial3D.new()
			gm.albedo_color = Color(.55, .75, .9, .55)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.metallic = .6
			gm.roughness = .05
			gm.emission_enabled = true
			gm.emission = Color(.4, .7, 1)
			gm.emission_energy_multiplier = .6
			b.material_override = gm
			b.position.y = .14
			node.add_child(b)
			var roof = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = .25
			cm.bottom_radius = .25
			cm.height = .9
			roof.mesh = cm
			roof.rotation_degrees = Vector3(0, 0, 90)
			roof.scale = Vector3(1, 1, .9)
			roof.position.y = .28
			roof.material_override = _glow_mat(Color(.95, .8, .4), 1.2)
			node.add_child(roof)
		"tower":
			var shaft = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = .03
			cm.bottom_radius = .07
			cm.height = 4.2
			shaft.mesh = cm
			shaft.position.y = 2.1
			shaft.material_override = _mat(Color("#d7dadd"), false)
			node.add_child(shaft)
			var pod = MeshInstance3D.new()
			var sm = SphereMesh.new()
			sm.radius = .16
			sm.height = .22
			pod.mesh = sm
			pod.position.y = 3.2
			pod.material_override = _glow_mat(Color(1, .35, .25), 1.6)
			node.add_child(pod)
			var tip = MeshInstance3D.new()
			var tm = SphereMesh.new()
			tm.radius = .03
			tm.height = .06
			tip.mesh = tm
			tip.position.y = 4.25
			tip.material_override = _glow_mat(Color(1, .1, .1), 6.0)
			node.add_child(tip)
		"wheel":
			var ring = MeshInstance3D.new()
			var tor = TorusMesh.new()
			tor.inner_radius = .5
			tor.outer_radius = .54
			tor.rings = 48
			ring.mesh = tor
			ring.rotation_degrees = Vector3(90, 0, 0)
			ring.position.y = .62
			ring.material_override = _glow_mat(Color(.3, .8, 1), 2.0)
			node.add_child(ring)
			spinners.append(ring)
			for sgn in [-1.0, 1.0]:
				var leg = MeshInstance3D.new()
				var lb = BoxMesh.new()
				lb.size = Vector3(.03, .7, .03)
				leg.mesh = lb
				leg.position = Vector3(sgn * .18, .33, 0)
				leg.rotation_degrees = Vector3(0, 0, -sgn * 15)
				leg.material_override = _mat(Color("#e6e8ea"), false)
				node.add_child(leg)
		"arena":
			var bowl = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = .55
			cm.bottom_radius = .45
			cm.height = .22
			cm.radial_segments = 48
			bowl.mesh = cm
			bowl.scale = Vector3(1.3, 1, 1)
			bowl.position.y = .11
			bowl.material_override = _mat(Color("#cfd4d8"), false)
			node.add_child(bowl)
			var top = MeshInstance3D.new()
			var tm = CylinderMesh.new()
			tm.top_radius = .5
			tm.bottom_radius = .55
			tm.height = .03
			tm.radial_segments = 48
			top.mesh = tm
			top.scale = Vector3(1.3, 1, 1)
			top.position.y = .235
			top.material_override = _glow_mat(Color(.6, .3, 1), 1.4)
			node.add_child(top)
		"dome":
			var d = MeshInstance3D.new()
			var sm = SphereMesh.new()
			sm.radius = .45
			sm.height = .45
			sm.is_hemisphere = true
			d.mesh = sm
			var gm = StandardMaterial3D.new()
			gm.albedo_color = Color(.5, .9, .6, .5)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.emission_enabled = true
			gm.emission = Color(.3, 1, .5)
			gm.emission_energy_multiplier = .8
			d.material_override = gm
			node.add_child(d)
		_:
			var sp = MeshInstance3D.new()
			var pm = PrismMesh.new()
			pm.size = Vector3(.18, 2.4, .18)
			sp.mesh = pm
			sp.position.y = 1.2
			sp.material_override = _glow_mat(Color(.9, .85, 1), 1.0)
			node.add_child(sp)
	root.add_child(node)
	landmarks_built[kind] = node
	if animate:
		node.scale = Vector3(1, .01, 1)
		var tw = create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for k in 6:
			var t2 = create_tween()
			t2.tween_interval(.4 + k * .4)
			t2.tween_callback(firework.bind(V(p, randf_range(2.0, 4.0)) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), [Color(1, .85, .3), Color(.4, .8, 1), Color(1, .4, .6)][k % 3]))


# ---------------------------------------------------------------- people
func follow_citizen(i: int) -> void:
	follow = -1
	follow_p = i
	t_dist = minf(t_dist, 3.0)
	citizen_clicked.emit(i)


## Opening day: ride along with one of the first people to use a new line.
func meet_first_rider(line_name: String) -> bool:
	var i = citizens.rider_on(line_name)
	if i < 0:
		return false
	follow_citizen(i)
	citizens._say(i, ["First day on the new line! Saves me twenty minutes.", "Finally! I've waited years for this line.", "Took the new line today. So much better than the drive."][randi() % 3])
	return true


## Follow somebody who is out and about right now (for the "Follow a person" button).
func follow_random_citizen() -> void:
	var opts = []
	for i in citizens.people.size():
		if citizens.people[i].state == "move":
			opts.append(i)
	if opts.size():
		follow_citizen(opts[randi() % opts.size()])


func set_clock(mul: float) -> void:
	clock_mul = mul


var speech = []   # live speech bubbles, so the screen never turns into a wall of text


func _citizen_said(i: int, text: String) -> void:
	speech = speech.filter(func(b): return is_instance_valid(b))
	var p = citizens.pos_of(i)
	if i != int(follow_p):
		# strangers only speak up when you're close, a few at a time, never on top of each other
		if dist > 30 or p.distance_to(target) > dist * .7 or speech.size() >= 3:
			return
		for b in speech:
			if b.position.distance_to(p) < dist * .25:
				return
	_bubble(p + Vector3(0, .15, 0), "%s: %s" % [citizens.people[i].name, text], .5)
	if fx_root.get_child_count() > 0:
		speech.append(fx_root.get_child(fx_root.get_child_count() - 1))


func _bubble(base: Vector3, text: String, rise: float) -> void:
	var lb = Label3D.new()
	lb.text = text
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.pixel_size = 0.0009
	lb.font_size = 22
	lb.outline_size = 10
	lb.width = 420
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.modulate = Color(1, 1, 1, 0)
	lb.outline_modulate = Color(0.08, 0.12, 0.18, 0)
	lb.no_depth_test = true
	lb.position = base
	fx_root.add_child(lb)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "modulate:a", 1.0, .4)
	tw.tween_property(lb, "outline_modulate:a", .9, .4)
	tw.tween_property(lb, "position", base + Vector3(0, rise, 0), 6.0)
	tw.chain().tween_property(lb, "modulate:a", 0.0, .8)
	tw.tween_property(lb, "outline_modulate:a", 0.0, .8)
	tw.chain().tween_callback(lb.queue_free)


# ---------------------------------------------------------------- Trent-Severn Waterway
## The canal channel, the lakes it crosses, its locks, the two hydraulic lift
## locks (Peterborough and Kirkfield) and the Big Chute marine railway.
func _waterway() -> void:
	var ww = Node3D.new()
	ww.name = "Waterway"
	root.add_child(ww)
	var pts = PackedVector2Array()
	for q in WW.ROUTE:
		pts.append(World.P(q[0], q[1]))
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ribbon(st, pts, .45, .012, Color(0.16, 0.34, 0.48))
	for lk in WW.LAKES:
		var c = World.P(lk[1][0], lk[1][1])
		var hx: float = lk[2][0] * 1000.0 / M_PER_UNIT
		var hy: float = lk[2][1] * 1000.0 / M_PER_UNIT
		var ang = deg_to_rad(lk[3])
		var ring = []
		for k in 40:
			var a = TAU * k / 40.0
			var e = Vector2(cos(a) * hx * (1 + .08 * sin(a * 3 + 1)), sin(a) * hy * (1 + .1 * cos(a * 5)))
			ring.append(c + e.rotated(ang))
		st.set_normal(Vector3.UP)
		for k in 40:
			st.set_color(Color(0.16, 0.34, 0.48))
			st.add_vertex(V(c, .011))
			st.add_vertex(V(ring[(k + 1) % 40], .011))
			st.add_vertex(V(ring[k], .011))
	_mesh(st, water_mat, false, ww)
	var stone = SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lk in WW.LOCKS:
		var p = World.P(lk[1][0], lk[1][1])
		# direction of the channel here
		var dir = Vector2.RIGHT
		var bd = 1e18
		for i in range(1, pts.size()):
			var q = Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
			if q.distance_to(p) < bd:
				bd = q.distance_to(p)
				dir = (pts[i] - pts[i - 1]).normalized()
		var side = Vector2(-dir.y, dir.x)
		var h: float = lk[3] / M_PER_UNIT * H_EXAG
		match lk[2]:
			"lift":
				# two great chambers side by side on rams, with towers between
				for sgn in [-1.0, 1.0]:
					var cc = p + side * sgn * .16
					var top = h * (0.5 if sgn < 0 else 1.0)
					_box(stone, cc, dir, .06, .06, top, 0, Color(0.3, 0.32, 0.35))       # the ram
					_box(stone, cc, dir, .55, .13, .07, top, Color(0.5, 0.52, 0.56))     # the steel tub
					_box(stone, cc, dir, .5, .1, .005, top + .07, Color(0.2, 0.45, 0.62)) # water in it
				_box(stone, p, dir, .14, .1, h + .12, 0, Color(0.72, 0.7, 0.66))
				_box(stone, p - dir * .3, dir, .1, .44, .05, h + .05, Color(0.45, 0.47, 0.5))
			"railway":
				# a ramp over the hill with a carriage
				_box(stone, p, dir, .9, .16, .02, 0, Color(0.42, 0.4, 0.38))
				for k in 6:
					_box(stone, p + dir * (-.4 + k * .16), dir, .03, .2, h * (1.0 - absf(k - 2.5) / 3.0), 0, Color(0.35, 0.33, 0.3))
				_box(stone, p, dir, .18, .14, .05, h * .9, Color(0.85, 0.6, 0.2))
			_:
				# a lock chamber with gates
				for sgn in [-1.0, 1.0]:
					_box(stone, p + side * sgn * .09, dir, .42, .04, .05 + h * .02, 0, Color(0.6, 0.6, 0.58))
				for sgn in [-1.0, 1.0]:
					_box(stone, p + dir * sgn * .2, dir, .03, .18, .06, 0, Color(0.32, 0.22, 0.14))
		var lb = Label3D.new()
		lb.text = ("🚢 " if lk[2] != "lock" else "⚓ ") + String(lk[0])
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.pixel_size = 0.0008
		lb.font_size = 22
		lb.outline_size = 8
		lb.modulate = Color(0.75, 0.9, 1.0)
		lb.outline_modulate = Color(0.04, 0.08, 0.14, .85)
		lb.position = V(p, .6 + h)
		ww.add_child(lb)
		lb.set_meta("ww_label", true)
	stone.generate_normals()
	var sm = _mat()
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(stone, sm, true, ww)
	var lb2 = Label3D.new()
	lb2.text = "Trent-Severn Waterway"
	lb2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb2.fixed_size = true
	lb2.pixel_size = 0.0011
	lb2.font_size = 26
	lb2.outline_size = 10
	lb2.modulate = Color(0.6, 0.85, 1.0)
	lb2.outline_modulate = Color(0.04, 0.08, 0.14, .85)
	lb2.position = V(World.P(-78.6, 44.6), 3.0)
	ww.add_child(lb2)


## An oriented box: centre p, along dir (length) and across (width), from y0 up by h.
func _box(st: SurfaceTool, p: Vector2, dir: Vector2, length: float, width: float, h: float, y0: float, col: Color) -> void:
	var a = dir * length * .5
	var b = Vector2(-dir.y, dir.x) * width * .5
	var c = [p - a - b, p + a - b, p + a + b, p - a + b]
	st.set_color(col)
	var lo = []
	var hi = []
	for q in c:
		lo.append(V(q, y0))
		hi.append(V(q, y0 + h))
	for k in 4:
		var k2 = (k + 1) % 4
		# outward side normal (SurfaceTool would otherwise reuse the last normal set, e.g. a roof's)
		var mid: Vector2 = (c[k] + c[k2]) * .5 - p
		st.set_normal(Vector3(mid.x, 0, mid.y).normalized())
		st.add_vertex(lo[k]); st.add_vertex(hi[k]); st.add_vertex(hi[k2])
		st.add_vertex(lo[k]); st.add_vertex(hi[k2]); st.add_vertex(lo[k2])
	st.set_normal(Vector3.UP)
	st.add_vertex(hi[0]); st.add_vertex(hi[2]); st.add_vertex(hi[1])
	st.add_vertex(hi[0]); st.add_vertex(hi[3]); st.add_vertex(hi[2])


# ---------------------------------------------------------------- festivals
var fest_root: Node3D
var fest_nodes = {}      # festival id -> Node3D of tents, lights, crowd and sign
var fest_day = -1
const FEST_COLS := {"ribs": [Color("#c0392b"), Color("#f2f2f2"), Color("#e67e22")], "music": [Color("#8e44ad"), Color("#2c3e50"), Color("#f1c40f")], "fair": [Color("#e74c3c"), Color("#f1c40f"), Color("#3498db"), Color("#ffffff")], "food": [Color("#7d3c98"), Color("#f5f5dc"), Color("#27ae60")], "culture": [Color("#f39c12"), Color("#16a085"), Color("#e91e63")], "lights": [Color("#00e5ff"), Color("#ff4081"), Color("#ffea00")]}


## Put up today's festivals and take down the ones that ended. Returns the ones that started today.
func festival_update(day: int) -> Array:
	if not built or day == fest_day:
		return []
	fest_day = day
	var on = Festivals.active(day)
	citizens.set_festivals(on)
	var ids = {}
	var started = []
	for f in on:
		ids[f[0]] = true
		if not fest_nodes.has(f[0]):
			fest_nodes[f[0]] = _fest_site(f)
			started.append(f)
	for id in fest_nodes.keys():
		if not ids.has(id):
			fest_nodes[id].queue_free()
			fest_nodes.erase(id)
	return started


func _fest_site(f: Array) -> Node3D:
	var n = Node3D.new()
	fest_root.add_child(n)
	var c = citizens.fest_spot(f[0])
	if c == Vector2.INF:
		c = World.P(f[3][0], f[3][1])
	# nudge inland if the street point is right at the water's edge
	for k in 8:
		if not in_water(c):
			break
		c += (World.P(f[3][0], f[3][1] + .01) - World.P(f[3][0], f[3][1])).normalized() * .3
	var cols: Array = FEST_COLS.get(f[6], FEST_COLS.fair)
	var r = RandomNumberGenerator.new()
	r.seed = hash(f[0])
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow = SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	# tents in two rings, a stage, and strings of lights between the tents
	var tents = []
	for k in 18:
		var a = k * TAU / 12.0 + r.randf() * .2
		var rad = .55 if k < 12 else .3
		var p = c + Vector2(cos(a), sin(a)) * rad * r.randf_range(.85, 1.15)
		var dir = Vector2(cos(a + PI / 2), sin(a + PI / 2))
		var col: Color = cols[k % cols.size()]
		_box(st, p, dir, .09, .07, .045, .03, Color(0.95, 0.95, 0.93))
		_box(st, p, dir, .1, .08, .018, .075, col)
		_box(st, p, dir, .06, .05, .014, .093, col.lightened(.2))
		tents.append(p)
	_box(st, c + Vector2(0, -.12), Vector2.RIGHT, .26, .14, .03, .03, Color(0.2, 0.2, 0.22))
	for k in tents.size():
		var a: Vector2 = tents[k]
		var b: Vector2 = tents[(k + 1) % tents.size()]
		for j in 6:
			var q = a.lerp(b, (j + .5) / 6.0)
			var sag = sin((j + .5) / 6.0 * PI) * .012
			_box(glow, q, Vector2.RIGHT, .008, .008, .008, .115 - sag, cols[j % cols.size()].lightened(.4))
	if f[6] == "lights":
		for k in 10:
			var q2 = c + Vector2(r.randf_range(-.8, .8), r.randf_range(-.8, .8))
			_box(glow, q2, Vector2.RIGHT, .02, .02, 2.5, .03, cols[k % cols.size()])
	st.generate_normals()
	_mesh(st, _mat(), true, n)
	var gm = _mat(Color(2.2, 2.2, 2.2), true, true)
	_mesh(glow, gm, false, n)
	# the crowd
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap = CapsuleMesh.new()
	cap.radius = .007
	cap.height = .03
	cap.radial_segments = 6
	cap.rings = 1
	mm.mesh = cap
	mm.instance_count = 160
	for k in 160:
		var a2 = r.randf() * TAU
		var d2 = sqrt(r.randf()) * .5
		mm.set_instance_transform(k, Transform3D(Basis(), V(c + Vector2(cos(a2), sin(a2)) * d2, .062)))
		mm.set_instance_color(k, Color.from_hsv(r.randf(), r.randf_range(.3, .8), r.randf_range(.4, .95)))
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat()
	mmi.visibility_range_end = 60.0
	n.add_child(mmi)
	var lb = _sign_label("%s %s" % [Festivals.ICON.get(f[6], "🎉"), f[1]], Color(1, .9, .5))
	lb.font_size = 26
	lb.position = V(c, 1.1)
	n.add_child(lb)
	return n


# ---------------------------------------------------------------- policies you can see on the street
var policy_root: Node3D
var rider_root: Node3D
var rider_labels = {}       # line name -> Label3D
var labels_off = false      # photo mode
var _rider_t = 0.0
var pol_seen = {}           # what the street shows now, so the year card can say what changed


## Toll gantries on the highways, charge gantries around downtown, red bus lanes.
func policy_update() -> void:
	if not built:
		return
	for c in policy_root.get_children():
		c.queue_free()
	var pol: Dictionary = sim.st.get("pol", {})
	var bans: Dictionary = sim.st.get("prov", {}).get("bans", {})
	var toll = 0.0 if bans.get("toll") else float(pol.get("toll", 0.0))
	var cordon = 0.0 if bans.get("cordon") else float(pol.get("cordon", 0.0))
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roads: Array = world.osm.roads.r
	var steel = Color("#9aa3aa")
	var placed = []
	# highway tolls: a gantry every few kilometres
	if toll > 0:
		for a in roads[0]:
			var pts: PackedVector2Array = world._dec(a, 1, 10)
			var run = 0.0
			for i in range(1, pts.size()):
				var seg = pts[i] - pts[i - 1]
				run += seg.length()
				if run < 28.0 or seg.length() < .05:
					continue
				run = 0.0
				if _near_any(placed, pts[i], 10.0) or placed.size() > 90:
					continue
				placed.append(pts[i])
				_gantry(st, pts[i], seg.normalized(), .5, steel, Color(0.2, 0.55, 0.95))
	var n_toll = placed.size()
	# downtown charge: gantries where main streets cross into the zone
	if cordon > 0:
		for c in [0, 1, 2]:
			for a in roads[c]:
				var pts: PackedVector2Array = world._dec(a, 1, 10)
				for i in range(1, pts.size()):
					if citizens.in_cordon(pts[i]) == citizens.in_cordon(pts[i - 1]):
						continue
					var m = (pts[i] + pts[i - 1]) * .5
					if _near_any(placed, m, 1.2):
						continue
					placed.append(m)
					_gantry(st, m, (pts[i] - pts[i - 1]).normalized(), .36 if c < 2 else .22, steel, Color(0.95, 0.65, 0.15))
		var a0 = World.P(Citizens.CORDON[0], Citizens.CORDON[3])
		var b0 = World.P(Citizens.CORDON[2], Citizens.CORDON[1])
		var lb = _sign_label("🚦 Downtown charge $%d/day" % roundi(cordon), Color(1, .8, .3))
		lb.position = V(Vector2((a0.x + b0.x) * .5, a0.y), 1.6)
		policy_root.add_child(lb)
	# bus lanes: red paint on the routes in places that funded faster buses
	var lanes = SurfaceTool.new()
	lanes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_lanes = 0
	for r in citizens.routes:
		var z: int = r.z
		var zs: Dictionary = sim.st.z[z]
		var ci = _city_of(z)
		var cb = float(sim.st.city[ci].bus) if ci >= 0 else 100.0
		var fast = float(zs.get("brt", 0.0)) > 0 or float(zs.get("busX", 0.0)) > 0 or cb >= 160.0
		r.speed = 34.0 if fast else 26.0
		if fast:
			ribbon(lanes, r.pts, .045, .0515, Color(0.62, 0.14, 0.11))
			n_lanes += 1
	if n_lanes:
		_mesh(lanes, road_mat, false, policy_root)
	if placed.size():
		_mesh(st, _mat(), true, policy_root)
	pol_seen = {"toll": toll, "cordon": cordon, "tolls": n_toll, "gantries": placed.size() - n_toll, "lanes": n_lanes}


func _city_of(z: int) -> int:
	return int(sim.CITY_OF[z]) if z >= 0 and z < sim.CITY_OF.size() else -1


func _near_any(list: Array, p: Vector2, r: float) -> bool:
	for q in list:
		if q.distance_to(p) < r:
			return true
	return false


## A gantry over the road: two posts, a beam, and a lit panel.
func _gantry(st: SurfaceTool, p: Vector2, dir: Vector2, w: float, steel: Color, panel: Color) -> void:
	var side = Vector2(-dir.y, dir.x)
	for s2 in [-1.0, 1.0]:
		_box(st, p + side * w * .5 * s2, dir, .025, .025, .2, .05, steel)
	_box(st, p, dir, .03, w + .04, .025, .24, steel)
	_box(st, p, dir, .012, w * .6, .05, .19, panel)


func _sign_label(t: String, col: Color) -> Label3D:
	var lb = Label3D.new()
	lb.text = t
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.pixel_size = 0.0011
	lb.font_size = 24
	lb.outline_size = 10
	lb.modulate = col
	lb.outline_modulate = Color(0.05, 0.08, 0.12, .85)
	lb.no_depth_test = true
	return lb


## "Line 5 Eglinton · 214 riders today" over each open line, when you are close enough to care.
func _update_rider_labels() -> void:
	var vis = dist < 70.0 and citizens.visible and not labels_off
	rider_root.visible = vis
	if not vis:
		return
	var seen = {}
	var placed_lb = []
	for R in citizens.rails:
		var nm: String = R.name
		if seen.has(nm):
			continue
		seen[nm] = true
		var n: int = citizens.riders.get(nm, 0)
		var y: int = citizens.riders_prev.get(nm, 0)
		var lb: Label3D = rider_labels.get(nm)
		if lb == null or not is_instance_valid(lb):
			lb = _sign_label("", Color(1, 1, 1))
			lb.font_size = 20
			rider_root.add_child(lb)
			rider_labels[nm] = lb
		# sit over the part of the line nearest the camera
		var tp = Vector2(target.x, target.z)
		var s = Citizens._s_on(R.pts, R.cum, tp)
		var q: Vector2 = Citizens._at(R.pts, R.cum, s)[0]
		lb.position = V(q, .9)
		lb.visible = q.distance_to(tp) < dist * .8
		for other in placed_lb:
			if other.distance_to(q) < dist * .12:
				lb.visible = false
				break
		if lb.visible:
			placed_lb.append(q)
		var txt = "%s · %d %s today" % [nm, n, "rider" if n == 1 else "riders"]
		if y > 0:
			txt += " (yesterday %d)" % y
		lb.text = txt


# ---------------------------------------------------------------- Toronto Island and Billy Bishop
var plane: MeshInstance3D
var runway = []


func _hp(q: Array) -> Vector2:
	return World.P(q[0], q[1])


func _harbour() -> void:
	var hb = Node3D.new()
	hb.name = "Harbour"
	root.add_child(hb)
	var r0 = _hp(Harbour.RUNWAY[0])
	var r1 = _hp(Harbour.RUNWAY[1])
	runway = [r0, r1]
	var dir = (r1 - r0).normalized()
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ribbon(st, PackedVector2Array([r0 - dir * .3, r1 + dir * .3]), .5, .028, Color(0.45, 0.5, 0.42))   # grass strip
	ribbon(st, PackedVector2Array([r0, r1]), .3, .031, Color(0.2, 0.21, 0.23))                           # the runway
	var L = r0.distance_to(r1)
	var k = 0.4
	while k < L - .4:
		ribbon(st, PackedVector2Array([r0 + dir * k, r0 + dir * (k + .25)]), .018, .033, Color(0.95, 0.95, 0.95))
		k += .5
	for e in [[r0, 1.0], [r1, -1.0]]:
		for j in 6:
			var off = (Vector2(-dir.y, dir.x)) * (-.11 + j * .044)
			ribbon(st, PackedVector2Array([e[0] + off + dir * e[1] * .05, e[0] + off + dir * e[1] * .3]), .02, .033, Color(0.95, 0.95, 0.95))
	_mesh(st, _mat(), false, hb)
	var bx = SurfaceTool.new()
	bx.begin(Mesh.PRIMITIVE_TRIANGLES)
	var term = _hp(Harbour.AIR_TERMINAL)
	_box(bx, term, dir, .7, .22, .14, .02, Color(0.78, 0.8, 0.83))                     # terminal
	_box(bx, term + Vector2(-dir.y, dir.x) * .12, dir, .66, .03, .1, .03, Color(0.25, 0.4, 0.55))   # glass front
	_box(bx, term + dir * .5, dir, .12, .12, .3, .02, Color(0.85, 0.86, 0.88))         # control tower
	_box(bx, term + dir * .5, dir, .16, .16, .06, .32, Color(0.25, 0.4, 0.55))
	for q in Harbour.TUNNEL:
		_box(bx, _hp(q), dir, .16, .12, .1, .02, Color(0.35, 0.55, 0.7))               # tunnel pavilions
	var fterm = _hp(Harbour.FERRY_TERMINAL)
	_box(bx, fterm, Vector2.RIGHT, .5, .12, .06, .015, Color(0.55, 0.45, 0.35))          # ferry terminal piers
	for d in Harbour.DOCKS:
		_box(bx, _hp(d[1]), Vector2.RIGHT, .3, .08, .04, .015, Color(0.55, 0.45, 0.35))
	for q in Harbour.AIR_FERRY:
		_box(bx, _hp(q), dir, .14, .1, .04, .015, Color(0.55, 0.45, 0.35))
	bx.generate_normals()
	var m = _mat()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(bx, m, true, hb)
	for lb in [["✈ Island Airport", term + Vector2(0, -.4), .5], ["🚶 Airport tunnel", _hp(Harbour.TUNNEL[0]) + Vector2(0, -.2), .35], ["⛴ Harbour Ferry Terminal", fterm + Vector2(0, -.3), .35], ["🏖 Island Park", _hp(Harbour.ISLAND_LABEL), .6]]:
		var l3 = Label3D.new()
		l3.text = lb[0]
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l3.fixed_size = true
		l3.pixel_size = 0.0008
		l3.font_size = 22
		l3.outline_size = 8
		l3.modulate = Color(0.9, 0.95, 1.0)
		l3.outline_modulate = Color(0.04, 0.08, 0.14, .85)
		l3.position = V(lb[1], lb[2])
		hb.add_child(l3)
	for d in Harbour.DOCKS:
		var l4 = Label3D.new()
		l4.text = "⛴ " + d[0]
		l4.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l4.fixed_size = true
		l4.pixel_size = 0.0007
		l4.font_size = 20
		l4.outline_size = 8
		l4.outline_modulate = Color(0.04, 0.08, 0.14, .85)
		l4.position = V(_hp(d[1]), .3)
		hb.add_child(l4)
	plane = MeshInstance3D.new()
	plane.mesh = VehicleMeshes.plane()
	plane.material_override = veh_mat
	hb.add_child(plane)


## Planes take off and land at Billy Bishop every few minutes.
func _update_plane() -> void:
	if plane == null or runway.is_empty():
		return
	var r0: Vector2 = runway[0]
	var r1: Vector2 = runway[1]
	var dir = (r1 - r0).normalized()
	var L = r0.distance_to(r1)
	var cyc = fposmod(t_anim, 70.0)
	var pos = Vector3.ZERO
	var head = dir
	var show = true
	var term = _hp(Harbour.AIR_TERMINAL)
	if cyc < 6.0:
		# waiting at the terminal
		pos = V(term + Vector2(-dir.y, dir.x) * -.25, .03)
	elif cyc < 9.0:
		# taxi to the west end
		var t = (cyc - 6.0) / 3.0
		pos = V((term + Vector2(-dir.y, dir.x) * -.25).lerp(r0, t), .03)
		head = (r0 - term).normalized()
	elif cyc < 24.0:
		# take-off roll and climb out east over the harbour
		var t2 = cyc - 9.0
		var sdist = .5 * .12 * t2 * t2
		var h = maxf(0.0, sdist - L * .6) * .18
		pos = V(r0 + dir * sdist, .03 + h)
	elif cyc < 40.0:
		show = false
	elif cyc < 58.0:
		# approach from the east and land toward the west
		var t3 = (cyc - 40.0) / 18.0
		var far = r1 + dir * 26.0
		var touch = r1 - dir * L * .2
		if t3 < .75:
			var u = t3 / .75
			pos = V(far.lerp(touch, u), .03 + (1.0 - u) * 4.0)
		else:
			var u2 = (t3 - .75) / .25
			pos = V(touch.lerp(r0 + dir * L * .25, 1.0 - pow(1.0 - u2, 2.0)), .03)
		head = -dir
	else:
		var t4 = (cyc - 58.0) / 12.0
		pos = V((r0 + dir * L * .25).lerp(term + Vector2(-dir.y, dir.x) * -.25, t4), .03)
		head = ((term - r0)).normalized()
	plane.visible = show
	if show:
		var h3 = Vector3(head.x, 0, head.y)
		plane.transform = Transform3D(Basis.looking_at(h3, Vector3.UP) if h3.length() > .1 else Basis(), pos)
