# Curved rounded-corner 3D playing card mesh (eliminates sharp corners & white edge artifacts!)
extends MeshInstance

const UV_INSET = 0.028
const CORNER_RX = 0.065
const CORNER_RZ = 0.046
const CORNER_SEGS = 6

func _build_perimeter() -> Array:
	var pts: Array = []
	var corners = [
		[ 0.5 - CORNER_RX,  0.5 - CORNER_RZ, 0.0,        PI * 0.5 ],
		[-0.5 + CORNER_RX,  0.5 - CORNER_RZ, PI * 0.5,   PI       ],
		[-0.5 + CORNER_RX, -0.5 + CORNER_RZ, PI,         PI * 1.5 ],
		[ 0.5 - CORNER_RX, -0.5 + CORNER_RZ, PI * 1.5,   PI * 2.0 ],
	]
	for c in corners:
		var cx: float = c[0]
		var cz: float = c[1]
		var a0: float = c[2]
		var a1: float = c[3]
		for i in range(CORNER_SEGS + 1):
			var t: float = float(i) / float(CORNER_SEGS)
			var ang: float = lerp(a0, a1, t)
			pts.append(Vector2(cx + cos(ang) * CORNER_RX, cz + sin(ang) * CORNER_RZ))
	return pts

func _uv_front(p: Vector2) -> Vector2:
	var u: float = UV_INSET + (p.x + 0.5) * (1.0 - 2.0 * UV_INSET)
	var v: float = UV_INSET + (p.y + 0.5) * (1.0 - 2.0 * UV_INSET)
	return Vector2(u, v)

func _uv_back(p: Vector2) -> Vector2:
	var u: float = UV_INSET + (0.5 - p.x) * (1.0 - 2.0 * UV_INSET)
	var v: float = UV_INSET + (p.y + 0.5) * (1.0 - 2.0 * UV_INSET)
	return Vector2(u, v)

func _init():
	var pts: Array = _build_perimeter()
	var n: int = pts.size()

	# Surface 0: Front face (+Y) + smooth curved perimeter rim
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_uv = Vector2(0.5, 0.5)
	var c_top = Vector3(0.0, 0.5, 0.0)
	for i in range(n):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % n]
		# Clockwise winding from +Y in Godot -> outward +Y front face!
		st.add_normal(Vector3.UP)
		st.add_uv(c_uv)
		st.add_vertex(c_top)
		st.add_normal(Vector3.UP)
		st.add_uv(_uv_front(p0))
		st.add_vertex(Vector3(p0.x, 0.5, p0.y))
		st.add_normal(Vector3.UP)
		st.add_uv(_uv_front(p1))
		st.add_vertex(Vector3(p1.x, 0.5, p1.y))

	# Smooth curved outer rim (outward CW winding, maps to inset card edge so zero white edge shows!)
	for i in range(n):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % n]
		var edge: Vector2 = (p1 - p0).normalized()
		var nrm = Vector3(edge.y, 0.0, -edge.x).normalized()
		var uv0 = _uv_front(p0)
		var uv1 = _uv_front(p1)
		var t0 = Vector3(p0.x, 0.5, p0.y)
		var t1 = Vector3(p1.x, 0.5, p1.y)
		var b0 = Vector3(p0.x, -0.5, p0.y)
		var b1 = Vector3(p1.x, -0.5, p1.y)
		st.add_normal(nrm); st.add_uv(uv0); st.add_vertex(t0)
		st.add_normal(nrm); st.add_uv(uv0); st.add_vertex(b0)
		st.add_normal(nrm); st.add_uv(uv1); st.add_vertex(t1)
		st.add_normal(nrm); st.add_uv(uv1); st.add_vertex(t1)
		st.add_normal(nrm); st.add_uv(uv0); st.add_vertex(b0)
		st.add_normal(nrm); st.add_uv(uv1); st.add_vertex(b1)

	mesh = st.commit()

	# Surface 1: Back face (-Y)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_bot = Vector3(0.0, -0.5, 0.0)
	for i in range(n):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % n]
		# Clockwise winding from -Y in Godot -> outward -Y back face!
		st.add_normal(Vector3.DOWN)
		st.add_uv(c_uv)
		st.add_vertex(c_bot)
		st.add_normal(Vector3.DOWN)
		st.add_uv(_uv_back(p1))
		st.add_vertex(Vector3(p1.x, -0.5, p1.y))
		st.add_normal(Vector3.DOWN)
		st.add_uv(_uv_back(p0))
		st.add_vertex(Vector3(p0.x, -0.5, p0.y))

	mesh = st.commit(mesh)
