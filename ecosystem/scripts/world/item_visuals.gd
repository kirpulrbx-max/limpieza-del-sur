class_name ItemVisuals
extends RefCounted
## Modelo 3D de cada objeto: usa un modelo de Poly Haven ("asset:<id>") o uno procedural
## con materiales de cristal, metal pulido y emisión. Lo usan el mundo y los iconos.


static func make(d: ItemDef) -> Node3D:
	if d.model.begins_with("asset:"):
		var n := AssetLib.instance(d.model.substr(6), d.model_height)
		if n:
			return n
	var root := Node3D.new()
	root.name = String(d.id)
	var h := d.model_height
	var c := d.color
	match d.model:
		"leaves":
			var mat := ProcMesh.plant_mat(c, 0.05, 0.5, 0.0)
			for i in 5:
				var pivot := Node3D.new()
				pivot.rotation = Vector3(-0.25 - 0.1 * (i % 2), TAU * i / 5.0, 0.15)
				pivot.position.y = 0.02 * i
				root.add_child(pivot)
				ProcMesh.add(pivot, ProcMesh.leaf(), mat, Vector3.ZERO, Vector3(1.4, 1.0, 0.75) * h)
		"shard":
			var g := ProcMesh.glass(Color(c, 0.55), 1.3, 0.6, 2.0)
			for i in 3:
				ProcMesh.add(root, ProcMesh.crystal(), g, Vector3((i - 1) * 0.08, h * 0.4, 0.03 * i), Vector3(0.35, 0.8 + 0.25 * i, 0.35) * h, Vector3(0.25 * (i - 1), i * 0.9, 0.2))
		"energy_crystal":
			ProcMesh.add(root, ProcMesh.crystal(), ProcMesh.glass(Color(c, 0.55), 2.2, 0.8, 1.8, 3.0), Vector3(0, h * 0.5, 0), Vector3(0.45, 1.0, 0.45) * h)
			ProcMesh.add(root, ProcMesh.crystal(), ProcMesh.glass(Color(c, 0.55), 2.2, 0.8, 1.8, 3.0), Vector3(0, h * 0.02, 0), Vector3(0.45, 0.4, 0.45) * h, Vector3(PI, 0, 0))
			ProcMesh.add(root, ProcMesh.sphere(0.05, 8), ProcMesh.neon(Color(1, 1, 1), 4.0), Vector3(0, h * 0.35, 0))
			ProcMesh.add(root, ProcMesh.torus(h * 0.3, h * 0.34, 32), ProcMesh.chrome(), Vector3(0, h * 0.25, 0), Vector3.ONE, Vector3(0.4, 0, 0.2))
		"algae":
			var mat2 := ProcMesh.plant_mat(c, 0.1, 0.8, 0.12)
			for i in 6:
				var pivot2 := Node3D.new()
				pivot2.rotation = Vector3(-1.35 + 0.08 * i, TAU * i / 6.0, 0)
				root.add_child(pivot2)
				ProcMesh.add(pivot2, ProcMesh.leaf(), mat2, Vector3.ZERO, Vector3(0.35, 1.0, 1.0) * h * 1.2)
		"mushroom":
			var stem := ProcMesh.gloss(Color(0.95, 0.95, 0.9), 0.4)
			var cap := ProcMesh.glass(Color(c, 0.75), 1.8, 0.5, 2.0, 2.0)
			for i in 3:
				var s := (1.0 - 0.25 * i) * h
				var off := Vector3(0.07 * i, 0, -0.05 * i)
				ProcMesh.add(root, ProcMesh.cylinder(0.025, 0.035, 1.0, 10), stem, off + Vector3(0, s * 0.35, 0), Vector3(s * 2.5, s * 0.7, s * 2.5))
				var hemi := SphereMesh.new()
				hemi.radius = 0.5
				hemi.height = 0.5
				hemi.is_hemisphere = true
				ProcMesh.add(root, hemi, cap, off + Vector3(0, s * 0.7, 0), Vector3(s * 0.55, s * 0.5, s * 0.55))
		"bottle":
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.22, h * 0.26, h * 0.7, 20), ProcMesh.glass(Color(0.85, 1.0, 1.0, 0.18), 0.4, 0.6), Vector3(0, h * 0.35, 0))
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.2, h * 0.23, h * 0.45, 20), ProcMesh.glass(Color(c, 0.85), 1.6, 0.3), Vector3(0, h * 0.24, 0))
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.08, h * 0.08, h * 0.2, 12), ProcMesh.glass(Color(0.85, 1.0, 1.0, 0.25), 0.4, 0.6), Vector3(0, h * 0.8, 0))
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.1, h * 0.1, h * 0.08, 12), ProcMesh.gloss(Color(0.75, 0.55, 0.35), 0.6), Vector3(0, h * 0.93, 0))
		"biomass":
			var mat3 := ProcMesh.gloss(c, 0.7)
			for i in 4:
				var a := TAU * i / 4.0
				ProcMesh.add(root, ProcMesh.sphere(0.5, 12), mat3, Vector3(cos(a) * h * 0.25, h * (0.25 + 0.1 * (i % 2)), sin(a) * h * 0.25), Vector3.ONE * h * 0.55)
			ProcMesh.add(root, ProcMesh.sphere(0.5, 12), ProcMesh.plant_mat(c.lightened(0.2), 0.1), Vector3(0, h * 0.5, 0), Vector3.ONE * h * 0.6)
		"core":
			ProcMesh.add(root, ProcMesh.sphere(0.5, 24), ProcMesh.glass(Color(c, 0.2), 1.0, 1.0, 1.6), Vector3(0, h * 0.5, 0), Vector3.ONE * h * 0.8)
			ProcMesh.add(root, ProcMesh.sphere(0.5, 16), ProcMesh.neon(c.lightened(0.3), 4.0), Vector3(0, h * 0.5, 0), Vector3.ONE * h * 0.32)
			for i in 3:
				ProcMesh.add(root, ProcMesh.torus(h * 0.42, h * 0.46, 40), ProcMesh.chrome(), Vector3(0, h * 0.5, 0), Vector3.ONE, Vector3(i * 1.05, i * 0.6, 0))
		"fragment":
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.45, h * 0.5, h * 0.15, 6), ProcMesh.white(), Vector3(0, h * 0.08, 0), Vector3.ONE, Vector3(0.25, 0, 0.1))
			ProcMesh.add(root, ProcMesh.torus(h * 0.25, h * 0.3, 6), ProcMesh.neon(c, 3.0), Vector3(0, h * 0.18, 0), Vector3.ONE, Vector3(0.25, 0, 0.1))
			ProcMesh.add(root, ProcMesh.sphere(0.5, 12), ProcMesh.glass(Color(0.6, 1.0, 1.0, 0.3), 1.2, 0.8), Vector3(0, h * 0.3, 0), Vector3.ONE * h * 0.3)
		"rare_seed":
			ProcMesh.add(root, ProcMesh.sphere(0.5, 18), ProcMesh.glass(Color(c, 0.7), 1.8, 0.9, 1.8, 2.0), Vector3(0, h * 0.45, 0), Vector3(0.55, 0.9, 0.55) * h)
			ProcMesh.add(root, ProcMesh.sphere(0.5, 10), ProcMesh.neon(Color(1, 0.9, 1), 3.0), Vector3(0, h * 0.45, 0), Vector3.ONE * h * 0.18)
		"legendary_seed":
			ProcMesh.add(root, ProcMesh.sphere(0.5, 20), ProcMesh.gloss(c, 0.1, 1.0, c, 1.2), Vector3(0, h * 0.45, 0), Vector3(0.6, 0.95, 0.6) * h)
			ProcMesh.add(root, ProcMesh.torus(h * 0.45, h * 0.5, 40), ProcMesh.neon(Color(1, 0.9, 0.6), 3.0), Vector3(0, h * 0.45, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0.3))
			ProcMesh.add(root, ProcMesh.sphere(0.5, 16), ProcMesh.glass(Color(1, 0.85, 0.4, 0.08), 1.0, 1.0, 1.4), Vector3(0, h * 0.45, 0), Vector3.ONE * h * 1.2)
		"egg":
			ProcMesh.add(root, ProcMesh.sphere(0.5, 24), ProcMesh.gloss(c, 0.25), Vector3(0, h * 0.5, 0), Vector3(0.75, 1.0, 0.75) * h)
			for i in 5:
				var a2 := TAU * i / 5.0
				ProcMesh.add(root, ProcMesh.sphere(0.5, 8), ProcMesh.neon(Color(0.4, 0.9, 1.0), 2.0), Vector3(cos(a2) * h * 0.3, h * (0.35 + 0.08 * i), sin(a2) * h * 0.3), Vector3.ONE * h * 0.1)
		"relic":
			ProcMesh.add(root, ProcMesh.cylinder(h * 0.35, h * 0.45, h * 0.12, 8), ProcMesh.gloss(Color(0.85, 0.88, 0.8), 0.5), Vector3(0, h * 0.06, 0))
			ProcMesh.add(root, ProcMesh.crystal(), ProcMesh.glass(Color(c, 0.5), 2.5, 1.0, 1.8, 2.5), Vector3(0, h * 0.55, 0), Vector3(0.5, 0.9, 0.5) * h)
			ProcMesh.add(root, ProcMesh.torus(h * 0.4, h * 0.44, 40), ProcMesh.gloss(Color(1, 0.8, 0.4), 0.1, 1.0), Vector3(0, h * 0.5, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
			ProcMesh.add(root, ProcMesh.leaf(), ProcMesh.plant_mat(Color(0.3, 0.9, 0.5), 0.3), Vector3(0, h * 0.12, 0), Vector3.ONE * h * 0.8, Vector3(-0.4, 0, 0))
		_:
			ProcMesh.add(root, ProcMesh.sphere(0.5, 16), ProcMesh.glass(Color(c, 0.5), 1.2, 0.6), Vector3(0, h * 0.5, 0), Vector3.ONE * h)
	return root
