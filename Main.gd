extends Node3D
var players: Array[Node3D] = []
var homes: Array[Vector3] = []
var ball: MeshInstance3D
var hud: Label
var clock := 0.0
var running := false
var score := [0,0]
var budget := 50000000
var rating := 70
var season := 1
var target := Vector3.ZERO
var rng := RandomNumberGenerator.new()
func mesh_box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	add_child(m)
	m.position = pos
	return m
func sphere(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func _ready():
	rng.randomize()
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0,65,62)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-60,-30,0)
	light.shadow_enabled = true
	for i in range(10):
		mesh_box(Vector3(-45+i*10,-0.3,0),Vector3(10,0.5,64),Color("#277844") if i%2==0 else Color("#328c4c"))
	for z in [-32,32]:
		mesh_box(Vector3(0,0,z),Vector3(100,0.03,0.18),Color.WHITE)
	for x in [-50,0,50]:
		mesh_box(Vector3(x,0,0),Vector3(0.18,0.03,64),Color.WHITE)
	for side in [-1,1]:
		for tier in range(5):
			mesh_box(Vector3(0,tier*0.8,side*(37+tier*2)),Vector3(112,1.5,2),Color("#30394c"))
		for j in range(11):
			var p := Node3D.new()
			add_child(p)
			var x := float(side)*(42.0 if j==0 else 10.0+float((j-1)/4)*12.0)
			p.position = Vector3(x,0,0 if j==0 else float((j-1)%4-1.5)*13)
			homes.append(p.position)
			players.append(p)
			var torso := sphere(p,Vector3(0,1.15,0),0.45,Color("#eb394d") if side<0 else Color("#327cfa"))
			torso.scale = Vector3(0.85,1.35,0.65)
			sphere(p,Vector3(0,1.95,0),0.25,Color("#c89b76"))
			for leg in [-1,1]:
				var limb := sphere(p,Vector3(leg*0.19,0.45,0),0.18,Color("#182238"))
				limb.scale = Vector3(0.8,2.5,0.8)
	ball = sphere(self,Vector3(0,0.25,0),0.25,Color.WHITE)
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.position = Vector2(12,12)
	var box := VBoxContainer.new()
	panel.add_child(box)
	hud = Label.new()
	hud.custom_minimum_size = Vector2(300,80)
	box.add_child(hud)
	for item in ["Start / Pause","Training","Transfer","Next season","Save","Load"]:
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(280,48)
		box.add_child(b)
		b.pressed.connect(action.bind(item))
	refresh()
func action(item: String):
	match item:
		"Start / Pause": running = not running
		"Training": rating = mini(99,rating+1)
		"Transfer":
			if budget >= 5000000:
				budget -= 5000000
				rating = mini(99,rating+3)
		"Next season":
			season += 1
			clock = 0
			score = [0,0]
			budget += 10000000
		"Save":
			var f := FileAccess.open("user://career.json",FileAccess.WRITE)
			if f: f.store_string(JSON.stringify({"budget":budget,"rating":rating,"season":season}))
		"Load":
			if FileAccess.file_exists("user://career.json"):
				var d = JSON.parse_string(FileAccess.get_file_as_string("user://career.json"))
				if d is Dictionary:
					budget = int(d.get("budget",budget))
					rating = int(d.get("rating",rating))
					season = int(d.get("season",season))
	refresh()
func refresh():
	hud.text = "WORLD MANAGER | Season %d\nHOME %d : %d AWAY | %02d min\nBudget: %d | Squad: %d" % [season,score[0],score[1],int(clock),budget,rating]
func _process(delta: float):
	if not running: return
	clock += delta*0.7
	if clock >= 90:
		clock = 90
		running = false
	if ball.position.distance_to(target)<0.8:
		target = Vector3(rng.randf_range(-49,49),0.25,rng.randf_range(-28,28))
		if absf(target.x)>46 and absf(target.z)<5:
			score[0 if target.x>0 else 1] += 1
	ball.position = ball.position.move_toward(target,delta*13)
	for i in range(players.size()):
		var p := players[i]
		var dest := homes[i].lerp(Vector3(ball.position.x,0,ball.position.z),0.35)
		p.position = p.position.move_toward(dest,delta*5)
		p.rotation.y = atan2(ball.position.x-p.position.x,ball.position.z-p.position.z)
	refresh()
