extends RefCounted
## Solid world-space primitives. UV.x selects a flat colour band. UV.y is the
## centreline height. UV2 holds the centreline in the XZ plane. The two
## material passes share vertices, so a bent trail never separates from its shell.
var vertices := PackedVector3Array()
var bands := PackedVector2Array()
var spine := PackedVector2Array()


func _face(a: Vector3, b: Vector3, c: Vector3, band: float, p := Vector3.ZERO, q := Vector3.ZERO, r := Vector3.ZERO) -> void:
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	for center in [p,q,r]:
		bands.append(Vector2(band,center.y))
		spine.append(Vector2(center.x,center.z))


func _tip(a: Vector3, b: Vector3, width: float, waist := 0.42, bias := 0.0) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized() * width
	var y := x.cross(axis)
	var mid := a.lerp(b, waist)
	var loop := [mid+x,mid+y,mid-x,mid-y]
	for j in 4:
		var u: Vector3 = loop[j]
		var v: Vector3 = loop[(j+1)%4]
		_face(a,u,v,[0.44,0.7,0.22,0.12][j]+bias,a,mid,mid)
		_face(b,v,u,[1.0,0.58,0.16,0.42][j]+bias,b,mid,mid)


func _beam(a: Vector3, b: Vector3, w: float, end: float, square := false, axial := false) -> void:
	# Bolt segments stretch along local Z. Keep their end caps in XY so
	# stretching a long link cannot turn a corner into a spike.
	var d := Vector3.BACK if axial else (b-a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y)<0.96 else Vector3.RIGHT).normalized()
	var y := x.cross(d)
	var loop := [x,y,-x,-y]
	if square: loop = [x+y,y-x,-x-y,x-y]
	for j in 4:
		var u: Vector3 = loop[j]
		var v: Vector3 = loop[(j+1)%4]
		var value: float = [0.54,1.0,0.17,0.35][j]
		_face(a+u*w,b+u*end,b+v*end,value,a,b,b)
		_face(b+v*end,a+v*w,a+u*w,value,b,a,a)
		_face(a,a+u*w,a+v*w,0.25,a,a,a)
		_face(b,b+v*end,b+u*end,0.86,b,b,b)


func _arc(start: float, span: float, lift: float, width: float, steps: int, radius := 1.0) -> void:
	var prev: Array = []
	var p := Vector3.ZERO
	for i in steps+1:
		var f := float(i)/steps
		var angle := start + span*f
		var d := Vector3(cos(angle),0,sin(angle))
		var w := width*(0.045+0.95*sin(f*PI)) if lift != 0 else width
		var center := d*(radius-w) + Vector3.UP*(lift*f*f)
		var q := center
		var loop := [center+d*w,center+Vector3.UP*w*1.35,center-d*w,center-Vector3.UP*w*0.55]
		for j in 4:
			var k := (j+1)%4
			if i>0:
				var band: float = [0.55,1.0,0.28,0.12][j]
				_face(prev[j],loop[j],loop[k],band,p,q,q)
				_face(loop[k],prev[k],prev[j],band,q,p,p)
			if i==0 or i==steps: _face(center,loop[j],loop[k],0.9,q,q,q)
		prev = loop
		p = q


## Inset basalt plates reveal the incandescent stone between them. Each
## triangle has its own rim, so the seams survive any camera direction.
func _plate(a: Vector3, b: Vector3, c: Vector3, index: int) -> void:
	var middle := (a+b+c)/3.0
	var inset := 0.13+0.15*absf(sin(index*3.7))
	var x := a.lerp(middle,inset)
	var y := b.lerp(middle,inset)
	var z := c.lerp(middle,inset)
	_face(x,y,z,-0.1-0.11*(index%3))
	for edge in [[a,b,y,x],[b,c,z,y],[c,a,x,z]]:
		_face(edge[0],edge[1],edge[2],1.0,middle,middle,middle)
		_face(edge[0],edge[2],edge[3],0.52,middle,middle,middle)


func _meteor() -> void:
	var back: Array[Vector3] = []
	var front: Array[Vector3] = []
	for i in 7:
		var angle := i*TAU/7
		var d := Vector3(cos(angle),sin(angle),0)
		back.append(d*(0.75+0.11*sin(i*1.8))+Vector3.FORWARD*0.41)
		front.append(d.rotated(Vector3.BACK,0.44)*(0.82+0.09*cos(i*2.1))+Vector3.BACK*0.34)
	for i in 7:
		var j := (i+1)%7
		_plate(back[i],back[j],front[i],i)
		_plate(front[i],front[j],back[j],i+1)
		_plate(front[i],front[j],Vector3(0.13,0.04,0.92),i+2)
		_plate(back[i],back[j],Vector3(-0.2,0,-0.85),i+3)


func make(shape: String) -> ArrayMesh:
	vertices.clear()
	bands.clear()
	spine.clear()
	match shape:
		"rim", "swirl":
			for i in 4 if shape=="rim" else 2:
				if shape=="rim": _arc(i*PI/2+0.055,PI/2-0.11,0,0.047,7)
				else: _arc(i*PI,2.94,0.68,0.12,13)
		"frame":
			for i in 4:
				var d := Vector3(1,0,1).rotated(Vector3.UP,i*PI/2)
				for v in [Vector3(d.x,0,0),Vector3(0,0,d.z)]:
					_beam(d,d-v*0.66,0.077,0.023,true)
				_beam(d,d+Vector3.UP*0.34,0.095,0.085,true)
				_tip(d+Vector3.UP*0.38,d+Vector3.UP*0.88,0.145)
		"meteor": _meteor()
		"comet":
			for i in 7:
				var a := TAU*i/7
				var d := Vector3(cos(a),sin(a),0)
				_tip(d*1.25+Vector3.BACK*(0.05+0.37*absf(sin(i*1.64))),d*0.66+Vector3.BACK,0.37,0.79)
			_beam(Vector3.ZERO,Vector3.BACK,0.014,0.95)
		"bolt":
			var a := Vector3.ZERO
			for i in 7:
				var b := Vector3([1.2,-1.6,0.42,2.1,-0.7,0.5,0][i],[1.15,-1.6,1.2,-0.9,1.8,0.1,0][i],float(i+1)/7)
				_beam(a,b,0.67,0.65,false,true)
				if i==3: _beam(b,b+Vector3(1.85,-1.9,0.19),0.39,0.02,false,true)
				a = b
		"ray":
			_beam(Vector3.ZERO,Vector3.BACK,1.0,0.72)
			for s in [-1,1]:
				_tip(Vector3(1.55*s,0,0.04),Vector3(1.25*s,0,0.94),0.19)
		"tail":
			_beam(Vector3.ZERO,Vector3.BACK,0.015,1.0)
			_beam(Vector3(0.85,0,0.24),Vector3(1.48,0,1),0.01,0.22)
		"gem","flame","stone","needle","beads":
			if shape=="stone":
				_beam(Vector3.FORWARD*0.49,Vector3.BACK*0.57,0.51,0.66,true)
				_tip(Vector3.BACK*0.21,Vector3.BACK,0.61)
			else:
				_tip(Vector3.FORWARD,Vector3.BACK,0.46 if shape=="needle" else 0.76,0.61)
				for i in 3:
					var d := Vector3(cos(i*TAU/3),sin(i*TAU/3),0)
					if shape=="beads": _tip(d*0.8+Vector3.FORWARD*0.8,d*0.8,0.28)
					elif shape=="flame": _tip(d*1.04+Vector3.FORWARD*1.52,d*0.36+Vector3.BACK*0.54,0.31)
					elif shape=="needle": _tip(d*0.82+Vector3.FORWARD,d*0.46,0.17)
		"cut","shatter","crown","spray","chips":
			var n := 4 if shape=="cut" else 9
			for i in n:
				var a := i*TAU/n
				var d := Vector3(cos(a),0,sin(a))
				var h := 0.55+0.45*cos(i*2.27)
				match shape:
					"crown":
						_tip(d*0.42,d*0.96+Vector3.UP*(0.54+0.8*h),0.116,0.28)
						_tip(d*0.58+Vector3.UP*(0.51+h),d*0.61+Vector3.UP*(0.68+h),0.052)
					"chips":
						var p := d*(0.45+h*0.35)+Vector3.UP*(0.15+0.6*h)
						_beam(p,p+d*0.14,0.066,0.074,true)
					"spray":
						_tip(d*0.45,d*(0.61+0.32*h)+Vector3.UP*(0.25+h),0.088)
					_:
						var v := (d+Vector3.UP*(0.18 if i%2 else -0.32)).normalized()
						_tip(-v*0.12,v*(1 if i%2 else 0.78),0.145 if n==4 else 0.092,0.28)
			if shape in ["cut","shatter","crown"]:
				_tip(Vector3.DOWN*0.55,Vector3.UP*(1.82 if shape=="crown" else 0.98),0.23,0.39)
		_: assert(false,shape)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = bands
	arrays[Mesh.ARRAY_TEX_UV2] = spine
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
