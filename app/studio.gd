extends Node3D

var shadows := Node3D.new()
var contacts := Node3D.new()

func _ready() -> void:
	add_child(shadows)
	shadows.add_child(contacts)
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 24
	camera.position = Vector3(1.88, 1.02, 1.83)
	camera.look_at(Vector3(0,0.365,0))
	for spec in [[Vector3(-42,36,0),0.82,Color("fff1df")],[Vector3(-28,-118,0),0.54,Color("dbe9ff")]]:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.365
	camera.environment = env
	shadow(Vector3.ZERO, Vector2(0.52,1.04), 0.3)
	for x in [-0.087,0.087]:
		for z in [-0.198,0.227]:
			shadow(Vector3(x,0.001,z), Vector2(0.19,0.28), 0.62)

func shadow(at: Vector3, size: Vector2, density: float) -> void:
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	patch.mesh = plane
	patch.position = at
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shadow.gdshader")
	mat.set_shader_parameter("density", density)
	patch.material_override = mat
	contacts.add_child(patch)



