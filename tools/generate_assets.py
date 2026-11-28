"""
Lego For Life — Procedural Studio-Quality Blender 5.3 Asset Generator
Exports beveled, authentic-ratio ABS LEGO bricks and cozy desk/shop/museum props as .glb files.

Scale convention (authentic LEGO 5:2 width-to-plate-height ratio, 5x enlarged for crisp tabletop visibility):
  STUD    = 0.040 m  (8.0 mm x 5)
  PLATE_H = 0.016 m  (3.2 mm x 5)
  BRICK_H = 0.048 m  (9.6 mm x 5 = 3 plates)
  STUD_R  = 0.012 m  (diameter 4.8 mm x 5 = 0.024 m)
  STUD_H  = 0.0085 m (1.7 mm x 5)
  GAP     = 0.0005 m (micro seam clearance so adjacent bricks show real plastic seam lines!)
  BEVEL   = 0.0012 m (micro chamfer catches studio highlights on every edge!)

Coordinate convention (Blender Z-up -> Godot Y-up via glTF export_yup=True):
  Blender +X  -> Godot +X (Right)
  Blender -Y  -> Godot +Z (Front, toward player)
  Blender +Y  -> Godot -Z (Back, toward iPad)
  Blender +Z  -> Godot +Y (Up)
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

PROJECT_ROOT = r"d:\Stuffs\Code Projects\PROJECTS\Dev Game Studio\Lego For Life"
BRICKS_DIR = os.path.join(PROJECT_ROOT, "assets", "bricks")
PROPS_DIR = os.path.join(PROJECT_ROOT, "assets", "props")
os.makedirs(BRICKS_DIR, exist_ok=True)
os.makedirs(PROPS_DIR, exist_ok=True)

STUD = 0.040
PLATE_H = 0.016
BRICK_H = 0.048
STUD_R = 0.012
STUD_H = 0.0085
GAP = 0.00045
BEVEL = 0.0011


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.22, metallic=0.0, alpha=1.0, coat=0.35):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if "Alpha" in bsdf.inputs:
            bsdf.inputs["Alpha"].default_value = alpha
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
        if "Coat Roughness" in bsdf.inputs:
            bsdf.inputs["Coat Roughness"].default_value = 0.14
    if alpha < 0.99:
        mat.blend_method = 'BLEND'
    return mat


def export_glb(objs, filepath):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials='EXPORT',
        export_normals=True,
        export_texcoords=True,
    )


def add_stud(bm, cx, cy, z_base, segments=20, side_axis=None):
    """Add a beveled LEGO stud at (cx, cy, z_base) pointing +Z (or along side_axis)."""
    r_outer = STUD_R
    r_top = STUD_R - 0.0009
    h = STUD_H
    h_chamfer = 0.0010

    # Build stud along local +Z, then transform if side_axis is set
    rings = [
        (0.0, r_outer),
        (h - h_chamfer, r_outer),
        (h, r_top),
    ]
    ring_verts = []
    for z_off, rad in rings:
        rv = []
        for i in range(segments):
            ang = (2.0 * math.pi * i) / segments
            vx = rad * math.cos(ang)
            vy = rad * math.sin(ang)
            v = bm.verts.new(Vector((vx, vy, z_off)))
            rv.append(v)
        ring_verts.append(rv)

    # Transform vertices
    if side_axis == "-Y":
        # Protrude toward Blender -Y (= Godot +Z front!)
        rot_m = Matrix.Rotation(math.radians(90), 4, 'X')
        trans_m = Matrix.Translation(Vector((cx, cy, z_base))) @ rot_m
    else:
        trans_m = Matrix.Translation(Vector((cx, cy, z_base)))

    for rv in ring_verts:
        for v in rv:
            v.co = trans_m @ v.co

    # Side quads (smooth shaded)
    for r_idx in range(len(ring_verts) - 1):
        r0 = ring_verts[r_idx]
        r1 = ring_verts[r_idx + 1]
        for i in range(segments):
            ni = (i + 1) % segments
            f = bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
            f.smooth = True

    # Top cap (flat)
    top_f = bm.faces.new(ring_verts[-1])
    top_f.smooth = False


def add_beveled_box(bm, min_x, max_x, min_y, max_y, min_z, max_z, bevel_w=BEVEL, segments=2):
    """Create a cleanly beveled rectangular prism in bmesh."""
    cx = 0.5 * (min_x + max_x)
    cy = 0.5 * (min_y + max_y)
    cz = 0.5 * (min_z + max_z)
    sx = max_x - min_x
    sy = max_y - min_y
    sz = max_z - min_z
    mat = Matrix.Translation(Vector((cx, cy, cz))) @ Matrix.Diagonal(Vector((sx, sy, sz, 1.0)))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = res["verts"]
    edges = list({e for v in verts for e in v.link_edges})
    if bevel_w > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=edges,
            offset=bevel_w,
            segments=segments,
            profile=0.5,
            affect='EDGES',
            clamp_overlap=True,
        )


def finalize_mesh_obj(name, bm, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


# ============================================================
# 1. STANDARD RECTANGULAR BRICKS & PLATES
# ============================================================
def build_rect_brick(name, sx, sz, plates, has_studs=True, snot_front=False):
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()

    w = sx * STUD - GAP * 2.0
    d = sz * STUD - GAP * 2.0
    h = plates * PLATE_H
    add_beveled_box(bm, -w * 0.5, w * 0.5, -d * 0.5, d * 0.5, 0.0, h)

    if has_studs:
        for ix in range(sx):
            for iz in range(sz):
                cx = (ix - (sx - 1) * 0.5) * STUD
                cy = (iz - (sz - 1) * 0.5) * STUD
                add_stud(bm, cx, cy, h)

    if snot_front:
        # Side stud protruding toward Blender -Y (= Godot +Z front)
        add_stud(bm, 0.0, -d * 0.5, h * 0.5, side_axis="-Y")

    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


# ============================================================
# 2. ROUND BRICKS & PLATES (2x2 Crown Plate, 1x1 Cylinder)
# ============================================================
def build_round_plate_2x2(name="plate_round_2x2"):
    clear_scene()
    mat = make_mat("ABS_Brick", (0.98, 0.85, 0.12, 1.0))
    bm = bmesh.new()

    rad = STUD - GAP
    h = PLATE_H
    segs = 32
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=rad,
        radius2=rad,
        depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5))),
    )
    # Bevel top & bottom rim edges
    rim_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.0001]
    bmesh.ops.bevel(bm, geom=rim_edges, offset=BEVEL, segments=2, affect='EDGES', clamp_overlap=True)
    for f in bm.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True

    # 4 top studs in 2x2 grid
    for ix in (-0.5, 0.5):
        for iy in (-0.5, 0.5):
            add_stud(bm, ix * STUD, iy * STUD, h)

    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_cylinder_1x1(name="cylinder_1x1", plates=3):
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()

    rad = STUD * 0.5 - GAP
    h = plates * PLATE_H
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=28,
        radius1=rad,
        radius2=rad,
        depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5))),
    )
    rim_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.0001]
    bmesh.ops.bevel(bm, geom=rim_edges, offset=BEVEL, segments=2, affect='EDGES', clamp_overlap=True)
    for f in bm.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True

    add_stud(bm, 0.0, 0.0, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


# ============================================================
# 3. SLOPES (45° 1x2, 2x2, 1x1 Cheese, Inverted 1x2, Curved 1x2)
#    All slope DOWN toward Blender -Y (= Godot +Z front!)
# ============================================================
def build_slope(name, sx, sz, plates, has_top_studs=True, nose_h=0.0075):
    """Standard LEGO slope: flat top over back 1 stud (+Y), sloping down to nose_h at front (-Y)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()

    hw = sx * STUD * 0.5 - GAP
    hd = sz * STUD * 0.5 - GAP
    h = plates * PLATE_H
    # Back flat plateau ends 1 stud forward from back edge (+hd -> +hd - STUD + GAP)
    y_ridge = hd - STUD + GAP if sz >= 2 else hd - STUD * 0.22

    # 2D profile in (y, z) extruded along X from -hw to +hw
    profile = [
        (hd, 0.0),         # bottom-back
        (-hd, 0.0),        # bottom-front
        (-hd, nose_h),     # nose lip
        (y_ridge, h),      # top-front ridge
        (hd, h),           # top-back
    ]
    v_left = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    v_right = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]

    # End caps
    bm.faces.new(list(reversed(v_left)))
    bm.faces.new(v_right)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((v_left[i], v_left[ni], v_right[ni], v_right[i]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL * 0.9, segments=2, affect='EDGES', clamp_overlap=True)

    if has_top_studs and sz >= 2:
        stud_y = hd - STUD * 0.5 + GAP
        for ix in range(sx):
            cx = (ix - (sx - 1) * 0.5) * STUD
            add_stud(bm, cx, stud_y, h)

    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_inverted_slope_1x2(name="slope_inv_1x2", sx=1):
    """Inverted LEGO 45° slope: 1-stud base at back (+Y), full 2-stud top overhanging toward front (-Y)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()

    hw = sx * STUD * 0.5 - GAP
    hd = STUD - GAP  # sz = 2
    h = BRICK_H
    y_base_front = hd - STUD + GAP
    lip = 0.0075

    profile = [
        (hd, 0.0),
        (y_base_front, 0.0),
        (-hd, h - lip),
        (-hd, h),
        (hd, h),
    ]
    v_left = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    v_right = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]

    bm.faces.new(list(reversed(v_left)))
    bm.faces.new(v_right)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((v_left[i], v_left[ni], v_right[ni], v_right[i]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL * 0.9, segments=2, affect='EDGES', clamp_overlap=True)

    # 2 top studs along Y
    for ix in range(sx):
        cx = (ix - (sx - 1) * 0.5) * STUD
        for iy in (-0.5, 0.5):
            add_stud(bm, cx, iy * STUD, h)

    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_curved_slope_1x2(name="slope_curved_1x2", sx=1, plates=2):
    """Smooth convex LEGO curved slope (like the Fox back in reference video 4!)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()

    hw = sx * STUD * 0.5 - GAP
    hd = STUD - GAP
    h = plates * PLATE_H
    lip = 0.006

    # Smooth quarter-ellipse curve from front nose (-hd, lip) up to back top (+hd, h)
    curve_steps = 10
    profile = [(hd, 0.0), (-hd, 0.0), (-hd, lip)]
    for i in range(1, curve_steps + 1):
        t = i / curve_steps
        ang = t * (math.pi * 0.5)
        y = -hd + (2.0 * hd) * (1.0 - math.cos(ang))
        z = lip + (h - lip) * math.sin(ang)
        profile.append((y, z))

    v_left = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    v_right = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]

    bm.faces.new(list(reversed(v_left)))
    bm.faces.new(v_right)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        f = bm.faces.new((v_left[i], v_left[ni], v_right[ni], v_right[i]))
        if i >= 2 and i < n - 1:
            f.smooth = True

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


# ============================================================
# 4. ROUND GOOGLY EYE TILE (Multi-material: White rim + Black pupil + White catchlight)
# ============================================================
def build_eye_tile(name="tile_round_1x1_eye"):
    clear_scene()
    mat_white = make_mat("EyeWhite", (0.97, 0.97, 0.98, 1.0), roughness=0.18)
    mat_black = make_mat("EyeBlack", (0.04, 0.04, 0.06, 1.0), roughness=0.10)
    mat_glint = make_mat("EyeGlint", (1.0, 1.0, 1.0, 1.0), roughness=0.05)

    # White disc base
    bm = bmesh.new()
    rad = STUD * 0.48
    h = PLATE_H * 0.72
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=28,
        radius1=rad, radius2=rad, depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5)))
    )
    rim_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.0001]
    bmesh.ops.bevel(bm, geom=rim_edges, offset=0.0012, segments=2, affect='EDGES', clamp_overlap=True)
    for f in bm.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True
    obj_base = finalize_mesh_obj("EyeBase", bm, mat_white)

    # Black pupil slightly offset forward/center
    bm_p = bmesh.new()
    bmesh.ops.create_cone(
        bm_p, cap_ends=True, cap_tris=False, segments=24,
        radius1=rad * 0.56, radius2=rad * 0.54, depth=0.0014,
        matrix=Matrix.Translation(Vector((0.001, -0.001, h + 0.0005)))
    )
    obj_pupil = finalize_mesh_obj("EyePupil", bm_p, mat_black)

    # White specular catchlight dot
    bm_g = bmesh.new()
    bmesh.ops.create_cone(
        bm_g, cap_ends=True, cap_tris=False, segments=16,
        radius1=rad * 0.17, radius2=rad * 0.16, depth=0.0010,
        matrix=Matrix.Translation(Vector((-0.0032, 0.0028, h + 0.0010)))
    )
    obj_glint = finalize_mesh_obj("EyeGlint", bm_g, mat_glint)

    export_glb([obj_base, obj_pupil, obj_glint], os.path.join(BRICKS_DIR, f"{name}.glb"))


# ============================================================
# 4B. SPECIALIZED ARCHITECTURAL, VEHICLE & SPACE BRICKS
# ============================================================
def build_wheel_tire(name="wheel_tire_1x2"):
    """Chunky rubber tire + metallic silver wheel hub for Supercars, F1, Batmobile & Rovers!"""
    clear_scene()
    mat_rubber = make_mat("TireRubber", (0.07, 0.075, 0.085, 1.0), roughness=0.78, coat=0.05)
    mat_rim = make_mat("WheelRim", (0.78, 0.80, 0.84, 1.0), roughness=0.22, metallic=0.88, coat=0.35)

    rad = STUD * 0.62
    width = STUD * 0.86
    cz = BRICK_H * 0.50

    # Tire cylinder rotated along X axle
    bm_t = bmesh.new()
    bmesh.ops.create_cone(
        bm_t, cap_ends=True, cap_tris=False, segments=28,
        radius1=rad, radius2=rad, depth=width,
        matrix=Matrix.Translation(Vector((0.0, 0.0, cz))) @ Matrix.Rotation(math.radians(90), 4, 'Y')
    )
    rim_edges = [e for e in bm_t.edges if abs(e.verts[0].co.x - e.verts[1].co.x) < 0.0005]
    bmesh.ops.bevel(bm_t, geom=rim_edges, offset=0.0032, segments=2, affect='EDGES', clamp_overlap=True)
    for f in bm_t.faces:
        if abs(f.normal.x) < 0.5:
            f.smooth = True
    obj_t = finalize_mesh_obj("TireBody", bm_t, mat_rubber)

    # Metallic hubcap disc protruding slightly on both X faces
    bm_r = bmesh.new()
    bmesh.ops.create_cone(
        bm_r, cap_ends=True, cap_tris=False, segments=20,
        radius1=rad * 0.58, radius2=rad * 0.58, depth=width + 0.0025,
        matrix=Matrix.Translation(Vector((0.0, 0.0, cz))) @ Matrix.Rotation(math.radians(90), 4, 'Y')
    )
    for f in bm_r.faces:
        if abs(f.normal.x) < 0.5:
            f.smooth = True
    obj_r = finalize_mesh_obj("WheelHub", bm_r, mat_rim)

    export_glb([obj_t, obj_r], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_windshield_2x2(name="windshield_2x2"):
    """Translucent smoked automotive / starfighter canopy slope (2x3x2)."""
    clear_scene()
    mat_glass = make_mat("CanopyGlass", (0.28, 0.42, 0.56, 1.0), roughness=0.08, alpha=0.58, coat=0.85)
    bm = bmesh.new()
    hw = STUD - GAP
    hd = STUD - GAP
    h = BRICK_H
    profile = [
        (hd, 0.0),
        (-hd, 0.0),
        (-hd, 0.007),
        (hd * 0.25, h),
        (hd, h),
    ]
    vl = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    vr = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]
    bm.faces.new(list(reversed(vl)))
    bm.faces.new(vr)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((vl[i], vl[ni], vr[ni], vr[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL, segments=2, affect='EDGES', clamp_overlap=True)
    obj = finalize_mesh_obj(name, bm, mat_glass)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_arch_1x3(name="arch_1x3"):
    """Classic LEGO 1x3 architectural arch brick (1 stud X, 3 plates Y, 3 studs Z)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    hw = STUD * 0.5 - GAP
    hd = STUD * 1.5 - GAP
    h = BRICK_H
    leg_d = STUD * 0.55
    arch_r = hd - leg_d
    arch_h = h - PLATE_H * 0.85

    # Extrude arch side silhouette along X
    profile = [
        (hd, 0.0),
        (hd - leg_d, 0.0),
    ]
    steps = 10
    for i in range(steps + 1):
        ang = (math.pi * i) / steps
        py = math.cos(ang) * arch_r
        pz = 0.004 + math.sin(ang) * (arch_h - 0.004)
        profile.append((py, pz))
    profile.extend([
        (-hd + leg_d, 0.0),
        (-hd, 0.0),
        (-hd, h),
        (hd, h),
    ])
    vl = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    vr = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]
    bm.faces.new(list(reversed(vl)))
    bm.faces.new(vr)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        f = bm.faces.new((vl[i], vl[ni], vr[ni], vr[i]))
        if 2 <= i < 2 + steps:
            f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for iy in (-1, 0, 1):
        add_stud(bm, 0.0, iy * STUD, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_arch_1x4(name="arch_1x4"):
    """Wide LEGO 1x4 classical bridge / temple gate / viaduct arch (1 stud X, 3 plates Y, 4 studs Z)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    hw = STUD * 0.5 - GAP
    hd = STUD * 2.0 - GAP
    h = BRICK_H
    leg_d = STUD * 0.62
    arch_r = hd - leg_d
    arch_h = h - PLATE_H * 0.78

    profile = [(hd, 0.0), (hd - leg_d, 0.0)]
    steps = 12
    for i in range(steps + 1):
        ang = (math.pi * i) / steps
        py = math.cos(ang) * arch_r
        pz = 0.004 + math.sin(ang) * (arch_h - 0.004)
        profile.append((py, pz))
    profile.extend([(-hd + leg_d, 0.0), (-hd, 0.0), (-hd, h), (hd, h)])
    vl = [bm.verts.new(Vector((-hw, y, z))) for (y, z) in profile]
    vr = [bm.verts.new(Vector((hw, y, z))) for (y, z) in profile]
    bm.faces.new(list(reversed(vl)))
    bm.faces.new(vr)
    n = len(profile)
    for i in range(n):
        ni = (i + 1) % n
        f = bm.faces.new((vl[i], vl[ni], vr[ni], vr[i]))
        if 2 <= i < 2 + steps:
            f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for iy in (-1.5, -0.5, 0.5, 1.5):
        add_stud(bm, 0.0, iy * STUD, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_tile_grille_1x2(name="tile_grille_1x2"):
    """Iconic LEGO 1x2 ribbed radiator / vent grille tile for supercars, locomotives, starships & pianos!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    hw = STUD * 0.5 - GAP
    hd = STUD - GAP
    base_h = PLATE_H * 0.52
    add_beveled_box(bm, -hw, hw, -hd, hd, 0.0, base_h, bevel_w=BEVEL * 0.65, segments=1)
    # 5 crisp parallel radiator ribs running across X
    rib_count = 5
    span_y = (hd - 0.004) * 2.0
    pitch = span_y / rib_count
    rib_t = pitch * 0.48
    for i in range(rib_count):
        cy = -(hd - 0.004) + (i + 0.5) * pitch
        add_beveled_box(bm, -hw + 0.002, hw - 0.002, cy - rib_t * 0.5, cy + rib_t * 0.5, base_h - 0.001, PLATE_H, bevel_w=0.0008, segments=1)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_round_plate_4x4(name="plate_round_4x4"):
    """Circular 4x4 LEGO round plate with 12 top studs for pagodas, saucers, lighthouses & arenas!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    rad = STUD * 2.0 - GAP
    h = PLATE_H
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=36,
        radius1=rad, radius2=rad, depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5)))
    )
    rim_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.0001]
    bmesh.ops.bevel(bm, geom=rim_edges, offset=BEVEL, segments=2, affect='EDGES', clamp_overlap=True)
    for f in bm.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True
    for ix in (-1.5, -0.5, 0.5, 1.5):
        for iy in (-1.5, -0.5, 0.5, 1.5):
            if ix * ix + iy * iy <= 2.6:
                add_stud(bm, ix * STUD, iy * STUD, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_blade_horn_1x2(name="blade_horn_1x2"):
    """Swept tapered LEGO dragon horn / Ninjago temple eave / mech blade (1x2x2)."""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    hw = STUD * 0.42
    hd = STUD - GAP
    h = PLATE_H * 2.0
    # 1x1 socket base at +Y plus swept curved upward blade tip pointing toward -Y
    add_beveled_box(bm, -hw, hw, 0.0, hd, 0.0, PLATE_H, bevel_w=BEVEL * 0.8, segments=1)
    # Tapered horn/fin sweeping forward & upward
    sections = [
        (0.05, hw * 0.88, PLATE_H * 0.25, PLATE_H * 0.95),
        (-0.25, hw * 0.72, PLATE_H * 0.42, PLATE_H * 1.15),
        (-0.62, hw * 0.46, PLATE_H * 0.82, PLATE_H * 1.52),
        (-0.96, hw * 0.14, PLATE_H * 1.55, PLATE_H * 2.00),
    ]
    rings = []
    for (fy, rx, z0, z1) in sections:
        y = fy * STUD
        r = [
            bm.verts.new(Vector((-rx, y, z0))),
            bm.verts.new(Vector((rx, y, z0))),
            bm.verts.new(Vector((rx, y, z1))),
            bm.verts.new(Vector((-rx, y, z1))),
        ]
        rings.append(r)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            f = bm.faces.new((a[k], a[nk], b[nk], b[k]))
            f.smooth = True
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_cone(name, sx, plates, top_ratio=0.44, has_stud=True):
    """Tapered LEGO cone (1x1 or 2x2) for rockets, castle spires, Eiffel Tower & turrets!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    rad = sx * STUD * 0.5 - GAP
    h = plates * PLATE_H
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=28,
        radius1=rad, radius2=rad * top_ratio, depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5)))
    )
    for f in bm.faces:
        if abs(f.normal.z) < 0.55:
            f.smooth = True
    if has_stud:
        add_stud(bm, 0.0, 0.0, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_dish_2x2(name="dish_2x2"):
    """Inverted radar dish / dome cap (2x2x1) for Millennium Falcon, Death Star & flowers!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    rad = STUD - GAP
    h = PLATE_H * 1.15
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=28,
        radius1=rad, radius2=rad * 0.52, depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5)))
    )
    for f in bm.faces:
        if abs(f.normal.z) < 0.6:
            f.smooth = True
    add_stud(bm, 0.0, 0.0, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_wing_wedge_2x3(name="wing_wedge_2x3"):
    """Swept symmetrical delta wedge wing plate (2x1x3) for Starfighters, Concorde, Space Shuttle!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    hw = STUD - GAP
    hd = STUD * 1.5 - GAP
    h = PLATE_H
    # Narrow nose at front (-Y), wide 2-stud base at back (+Y)
    pts = [
        (-hw, hd),
        (hw, hd),
        (hw * 0.38, -hd),
        (-hw * 0.38, -hd),
    ]
    vb = [bm.verts.new(Vector((x, y, 0.0))) for (x, y) in pts]
    vt = [bm.verts.new(Vector((x, y, h))) for (x, y) in pts]
    bm.faces.new(list(reversed(vb)))
    bm.faces.new(vt)
    for i in range(4):
        ni = (i + 1) % 4
        bm.faces.new((vb[i], vb[ni], vt[ni], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL * 0.85, segments=2, affect='EDGES', clamp_overlap=True)
    for ix in (-0.5, 0.5):
        add_stud(bm, ix * STUD, STUD, h)
    add_stud(bm, 0.0, 0.0, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


def build_round_plate_1x1(name="plate_round_1x1"):
    """Classic 1x1 round stud plate for headlights, Infinity Stones, blossoms & details!"""
    clear_scene()
    mat = make_mat("ABS_Brick", (0.85, 0.85, 0.85, 1.0))
    bm = bmesh.new()
    rad = STUD * 0.48
    h = PLATE_H
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=24,
        radius1=rad, radius2=rad, depth=h,
        matrix=Matrix.Translation(Vector((0.0, 0.0, h * 0.5)))
    )
    for f in bm.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True
    add_stud(bm, 0.0, 0.0, h)
    obj = finalize_mesh_obj(name, bm, mat)
    export_glb([obj], os.path.join(BRICKS_DIR, f"{name}.glb"))


# ============================================================
# 5. ENVIRONMENT PROPS (Organizer Tray, iPad Tablet, Plant, Box, Polybag, Pedestal, Gacha)
# ============================================================
def build_organizer_tray():
    """Exact cream 2x4 (8-compartment) rounded LEGO organizer tray from reference image 1!"""
    clear_scene()
    mat_cream = make_mat("TrayCream", (0.94, 0.90, 0.82, 1.0), roughness=0.28, coat=0.2)
    bm = bmesh.new()

    # Tray dimensions: width (X) = 0.34m, depth (Y) = 0.58m, height (Z) = 0.036m
    W = 0.34
    D = 0.58
    H = 0.036
    FLOOR = 0.007
    WALL = 0.011

    # Bottom slab
    add_beveled_box(bm, -W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, FLOOR, bevel_w=0.0025, segments=2)

    # Outer walls (left, right, front, back)
    add_beveled_box(bm, -W * 0.5, -W * 0.5 + WALL, -D * 0.5, D * 0.5, FLOOR - 0.001, H, bevel_w=0.0028, segments=2)
    add_beveled_box(bm, W * 0.5 - WALL, W * 0.5, -D * 0.5, D * 0.5, FLOOR - 0.001, H, bevel_w=0.0028, segments=2)
    add_beveled_box(bm, -W * 0.5, W * 0.5, -D * 0.5, -D * 0.5 + WALL, FLOOR - 0.001, H, bevel_w=0.0028, segments=2)
    add_beveled_box(bm, -W * 0.5, W * 0.5, D * 0.5 - WALL, D * 0.5, FLOOR - 0.001, H, bevel_w=0.0028, segments=2)

    # Center vertical divider (separates 2 columns)
    div_w = 0.009
    add_beveled_box(bm, -div_w * 0.5, div_w * 0.5, -D * 0.5 + WALL * 0.5, D * 0.5 - WALL * 0.5, FLOOR - 0.001, H - 0.003, bevel_w=0.0022, segments=2)

    # 3 horizontal dividers (separates 4 rows)
    inner_d = D - WALL * 2.0
    for r in range(1, 4):
        y_pos = -inner_d * 0.5 + (inner_d * r / 4.0)
        add_beveled_box(bm, -W * 0.5 + WALL * 0.5, W * 0.5 - WALL * 0.5, y_pos - div_w * 0.5, y_pos + div_w * 0.5, FLOOR - 0.001, H - 0.003, bevel_w=0.0022, segments=2)

    obj = finalize_mesh_obj("OrganizerTray", bm, mat_cream)
    export_glb([obj], os.path.join(PROPS_DIR, "organizer_tray.glb"))


def build_ipad_tablet():
    """Exact navy-indigo rounded iPad tablet on desktop stand from reference image 1!"""
    clear_scene()
    mat_case = make_mat("TabletCase", (0.17, 0.19, 0.36, 1.0), roughness=0.32, coat=0.25)
    mat_stand = make_mat("TabletStand", (0.12, 0.13, 0.22, 1.0), roughness=0.38, metallic=0.3)
    mat_screen = make_mat("ScreenMat", (0.02, 0.025, 0.05, 1.0), roughness=0.08, coat=0.5)

    # Tablet dimensions: W=0.68m, H=0.46m, T=0.024m, tilted back ~18 degrees
    W = 0.68
    H = 0.46
    T = 0.024
    BEZEL = 0.024

    # Body
    bm_body = bmesh.new()
    add_beveled_box(bm_body, -W * 0.5, W * 0.5, -T * 0.5, T * 0.5, 0.0, H, bevel_w=0.010, segments=4)
    obj_body = finalize_mesh_obj("TabletBody", bm_body, mat_case)

    # Stand base & angled support strut cleanly BEHIND the tilted tablet (never clips screen!)
    bm_stand = bmesh.new()
    add_beveled_box(bm_stand, -0.22, 0.22, -0.04, 0.16, -0.022, 0.0, bevel_w=0.004, segments=2)
    add_beveled_box(bm_stand, -0.06, 0.06, 0.065, 0.145, -0.005, 0.14, bevel_w=0.004, segments=2)
    obj_stand = finalize_mesh_obj("TabletStand", bm_stand, mat_stand)

    # Dedicated clean UV-mapped Screen Quad facing Blender -Y (= Godot +Z toward player!)
    sw = W - BEZEL * 2.0
    sh = H - BEZEL * 2.0
    sy = -T * 0.5 - 0.0012
    bm_scr = bmesh.new()
    uv_layer = bm_scr.loops.layers.uv.new("UVMap")
    v0 = bm_scr.verts.new(Vector((-sw * 0.5, sy, BEZEL)))
    v1 = bm_scr.verts.new(Vector((sw * 0.5, sy, BEZEL)))
    v2 = bm_scr.verts.new(Vector((sw * 0.5, sy, BEZEL + sh)))
    v3 = bm_scr.verts.new(Vector((-sw * 0.5, sy, BEZEL + sh)))
    f = bm_scr.faces.new((v0, v1, v2, v3))
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for loop, uv in zip(f.loops, uvs):
        loop[uv_layer].uv = uv
    obj_scr = finalize_mesh_obj("TabletScreen", bm_scr, mat_screen)

    # Tilt the tablet body & screen back gently (14 degrees) around X
    tilt_rad = math.radians(-14)
    for o in (obj_body, obj_scr):
        o.rotation_euler = (tilt_rad, 0.0, 0.0)
        o.location = (0.0, 0.0, 0.022)
    obj_stand.location = (0.0, 0.0, 0.022)

    export_glb([obj_body, obj_stand, obj_scr], os.path.join(PROPS_DIR, "ipad_tablet.glb"))


def build_potted_plant():
    """Terracotta pot with bright stylized green leaves (right side of reference desk!)."""
    clear_scene()
    mat_pot = make_mat("Terracotta", (0.85, 0.36, 0.11, 1.0), roughness=0.65, coat=0.0)
    mat_soil = make_mat("Soil", (0.24, 0.15, 0.09, 1.0), roughness=0.92, coat=0.0)
    mat_leaf = make_mat("LeafGreen", (0.14, 0.68, 0.22, 1.0), roughness=0.35, coat=0.15)

    # Pot body + rim
    bm_pot = bmesh.new()
    bmesh.ops.create_cone(
        bm_pot, cap_ends=True, segments=24, radius1=0.075, radius2=0.105, depth=0.16,
        matrix=Matrix.Translation(Vector((0.0, 0.0, 0.08)))
    )
    bmesh.ops.create_cone(
        bm_pot, cap_ends=True, segments=24, radius1=0.112, radius2=0.115, depth=0.032,
        matrix=Matrix.Translation(Vector((0.0, 0.0, 0.152)))
    )
    for f in bm_pot.faces:
        if abs(f.normal.z) < 0.6:
            f.smooth = True
    obj_pot = finalize_mesh_obj("Pot", bm_pot, mat_pot)

    # Soil mound
    bm_soil = bmesh.new()
    bmesh.ops.create_cone(
        bm_soil, cap_ends=True, segments=20, radius1=0.095, radius2=0.088, depth=0.02,
        matrix=Matrix.Translation(Vector((0.0, 0.0, 0.155)))
    )
    obj_soil = finalize_mesh_obj("Soil", bm_soil, mat_soil)

    # 7 arched stylized leaves radiating out
    bm_leaf = bmesh.new()
    for i in range(7):
        ang = (2.0 * math.pi * i) / 7.0 + (0.25 if i % 2 else 0.0)
        length = 0.18 + (i % 3) * 0.045
        width = 0.046
        tilt = 0.48 + (i % 2) * 0.22
        segs = 6
        prev_ring = None
        for s in range(segs + 1):
            t = s / segs
            r = t * length
            z_arc = 0.16 + math.sin(t * math.pi * 0.72) * (0.16 * tilt) + t * 0.07
            w_t = width * math.sin(t * math.pi) * (1.15 - 0.25 * t)
            if w_t < 0.004:
                w_t = 0.004
            c_dir = Vector((math.cos(ang), math.sin(ang), 0.0))
            side = Vector((-math.sin(ang), math.cos(ang), 0.0))
            p_l = c_dir * r - side * w_t + Vector((0, 0, z_arc))
            p_m = c_dir * r + Vector((0, 0, z_arc + 0.008 * math.sin(t * math.pi)))
            p_r = c_dir * r + side * w_t + Vector((0, 0, z_arc))
            ring = [bm_leaf.verts.new(p_l), bm_leaf.verts.new(p_m), bm_leaf.verts.new(p_r)]
            if prev_ring is not None:
                f1 = bm_leaf.faces.new((prev_ring[0], ring[0], ring[1], prev_ring[1]))
                f2 = bm_leaf.faces.new((prev_ring[1], ring[1], ring[2], prev_ring[2]))
                f1.smooth = True
                f2.smooth = True
            prev_ring = ring
    bmesh.ops.solidify(bm_leaf, geom=list(bm_leaf.faces), thickness=0.004)
    obj_leaf = finalize_mesh_obj("Leaves", bm_leaf, mat_leaf)

    export_glb([obj_pot, obj_soil, obj_leaf], os.path.join(PROPS_DIR, "potted_plant.glb"))


def build_lego_box():
    """Hinged LEGO Set Cardboard Box (base + separate lid with front art panel & tape seal tab)."""
    # Base box (hollow-feeling cardboard base)
    clear_scene()
    mat_box = make_mat("BoxBody", (0.14, 0.42, 0.86, 1.0), roughness=0.42, coat=0.15)
    mat_inner = make_mat("BoxCardboard", (0.82, 0.70, 0.52, 1.0), roughness=0.78, coat=0.0)
    W, D, H = 0.34, 0.24, 0.085
    WALL = 0.008

    bm = bmesh.new()
    add_beveled_box(bm, -W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, WALL, bevel_w=0.002, segments=2)
    add_beveled_box(bm, -W * 0.5, -W * 0.5 + WALL, -D * 0.5, D * 0.5, WALL, H, bevel_w=0.002, segments=2)
    add_beveled_box(bm, W * 0.5 - WALL, W * 0.5, -D * 0.5, D * 0.5, WALL, H, bevel_w=0.002, segments=2)
    add_beveled_box(bm, -W * 0.5, W * 0.5, -D * 0.5, -D * 0.5 + WALL, WALL, H, bevel_w=0.002, segments=2)
    add_beveled_box(bm, -W * 0.5, W * 0.5, D * 0.5 - WALL, D * 0.5, WALL, H, bevel_w=0.002, segments=2)
    obj_base = finalize_mesh_obj("LegoBoxBase", bm, mat_box)

    bm_in = bmesh.new()
    add_beveled_box(bm_in, -W * 0.5 + WALL, W * 0.5 - WALL, -D * 0.5 + WALL, D * 0.5 - WALL, WALL, WALL + 0.004, bevel_w=0.001, segments=1)
    obj_in = finalize_mesh_obj("LegoBoxInsert", bm_in, mat_inner)
    export_glb([obj_base, obj_in], os.path.join(PROPS_DIR, "lego_box_base.glb"))

    # Hinged Lid (origin at back top edge so rotating X flips the lid open cleanly!)
    clear_scene()
    mat_lid = make_mat("BoxLid", (0.18, 0.48, 0.92, 1.0), roughness=0.38, coat=0.2)
    mat_cover = make_mat("BoxArtMat", (0.96, 0.96, 0.96, 1.0), roughness=0.30, coat=0.25)
    mat_tape = make_mat("BoxSealTape", (0.98, 0.80, 0.14, 1.0), roughness=0.25, coat=0.3)

    bm_lid = bmesh.new()
    # Lid spans Y from -D to 0 (hinge at Y=0, Z=0!)
    add_beveled_box(bm_lid, -W * 0.5 - 0.003, W * 0.5 + 0.003, -D - 0.003, 0.003, -0.012, 0.010, bevel_w=0.0025, segments=2)
    obj_lid = finalize_mesh_obj("LegoBoxLid", bm_lid, mat_lid)

    # Top printed cover art quad
    bm_art = bmesh.new()
    uv_l = bm_art.loops.layers.uv.new("UVMap")
    pw = W - 0.024
    pd = D - 0.024
    v0 = bm_art.verts.new(Vector((-pw * 0.5, -D + 0.012, 0.011)))
    v1 = bm_art.verts.new(Vector((pw * 0.5, -D + 0.012, 0.011)))
    v2 = bm_art.verts.new(Vector((pw * 0.5, -0.012, 0.011)))
    v3 = bm_art.verts.new(Vector((-pw * 0.5, -0.012, 0.011)))
    f = bm_art.faces.new((v0, v1, v2, v3))
    for loop, uv in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        loop[uv_l].uv = uv
    obj_art = finalize_mesh_obj("LegoBoxCoverArt", bm_art, mat_cover)

    # Yellow seal tab on front lip
    bm_tab = bmesh.new()
    add_beveled_box(bm_tab, -0.042, 0.042, -D - 0.008, -D + 0.014, -0.026, 0.013, bevel_w=0.0018, segments=2)
    obj_tab = finalize_mesh_obj("LegoBoxSealTab", bm_tab, mat_tape)

    export_glb([obj_lid, obj_art, obj_tab], os.path.join(PROPS_DIR, "lego_box_lid.glb"))


def build_polybag():
    """Cuttable translucent LEGO brick pack: main pouch + detachable sealed top tear strip!"""
    # 1. Main clear pouch (openable at top +Y / Godot -Z edge)
    clear_scene()
    mat_bag = make_mat("PolybagPlastic", (0.94, 0.97, 1.0, 1.0), roughness=0.12, alpha=0.40, coat=0.65)
    mat_stripe = make_mat("BagStripe", (0.92, 0.68, 0.16, 1.0), roughness=0.30, coat=0.2)

    bm = bmesh.new()
    res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.075)
    for v in res["verts"]:
        v.co.x *= 1.30
        v.co.y *= 1.15
        v.co.z *= 0.42
        ripple = 0.0035 * math.sin(v.co.x * 58.0) * math.cos(v.co.y * 50.0)
        v.co.z += ripple + 0.032
    for f in bm.faces:
        f.smooth = True
    obj_bag = finalize_mesh_obj("PolybagBody", bm, mat_bag)

    # Bottom heat-sealed crimp
    bm_bot = bmesh.new()
    add_beveled_box(bm_bot, -0.095, 0.095, -0.098, -0.078, 0.026, 0.034, bevel_w=0.001, segments=1)
    obj_bot = finalize_mesh_obj("PolybagBottomCrimp", bm_bot, mat_stripe)
    export_glb([obj_bag, obj_bot], os.path.join(PROPS_DIR, "polybag.glb"))

    # 2. Detachable top tear/cut strip (sits along the +Y back edge so slicing detaches it!)
    clear_scene()
    mat_strip = make_mat("TearStrip", (0.94, 0.72, 0.18, 1.0), roughness=0.28, coat=0.25)
    mat_cutline = make_mat("CutLine", (0.92, 0.24, 0.20, 1.0), roughness=0.35, coat=0.1)
    bm_s = bmesh.new()
    add_beveled_box(bm_s, -0.098, 0.098, 0.078, 0.104, 0.026, 0.035, bevel_w=0.0012, segments=1)
    obj_strip = finalize_mesh_obj("PackTearStrip", bm_s, mat_strip)

    # Crisp red dashed-style scissor cut seam bar right along the cut line
    bm_c = bmesh.new()
    for i in range(7):
        x0 = -0.088 + i * 0.027
        add_beveled_box(bm_c, x0, x0 + 0.015, 0.074, 0.080, 0.033, 0.037, bevel_w=0.0005, segments=1)
    obj_cut = finalize_mesh_obj("PackCutSeam", bm_c, mat_cutline)
    export_glb([obj_strip, obj_cut], os.path.join(PROPS_DIR, "polybag_tear_strip.glb"))


def build_guide_booklet():
    """Printed folded LEGO Instruction Manual / Guide Map found inside the set box!"""
    clear_scene()
    mat_paper = make_mat("ManualPaper", (0.95, 0.93, 0.88, 1.0), roughness=0.72, coat=0.05)
    mat_cover = make_mat("ManualCover", (0.14, 0.24, 0.42, 1.0), roughness=0.38, coat=0.18)
    mat_band = make_mat("ManualBand", (0.90, 0.62, 0.14, 1.0), roughness=0.32, coat=0.15)
    mat_spine = make_mat("ManualSpine", (0.10, 0.16, 0.28, 1.0), roughness=0.45, coat=0.1)

    W, D, H = 0.16, 0.21, 0.010
    # Inner white paper page stack
    bm_p = bmesh.new()
    add_beveled_box(bm_p, -W * 0.5 + 0.003, W * 0.5 - 0.002, -D * 0.5 + 0.002, D * 0.5 - 0.002, 0.0015, H - 0.0015, bevel_w=0.0006, segments=1)
    obj_p = finalize_mesh_obj("ManualPages", bm_p, mat_paper)

    # Front & Back glossy printed cover sheets
    bm_c = bmesh.new()
    add_beveled_box(bm_c, -W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, 0.0018, bevel_w=0.0006, segments=1)
    add_beveled_box(bm_c, -W * 0.5, W * 0.5, -D * 0.5, D * 0.5, H - 0.0018, H, bevel_w=0.0006, segments=1)
    obj_c = finalize_mesh_obj("ManualCover", bm_c, mat_cover)

    # Left spine binding
    bm_sp = bmesh.new()
    add_beveled_box(bm_sp, -W * 0.5 - 0.001, -W * 0.5 + 0.006, -D * 0.5, D * 0.5, 0.0, H, bevel_w=0.001, segments=2)
    obj_sp = finalize_mesh_obj("ManualSpine", bm_sp, mat_spine)

    # Crisp amber header band + printed blueprint schematic diagram frame on front cover
    bm_b = bmesh.new()
    add_beveled_box(bm_b, -W * 0.5 + 0.012, W * 0.5 - 0.012, D * 0.5 - 0.044, D * 0.5 - 0.014, H - 0.0005, H + 0.0008, bevel_w=0.0004, segments=1)
    obj_b = finalize_mesh_obj("ManualHeaderBand", bm_b, mat_band)

    export_glb([obj_p, obj_c, obj_sp, obj_b], os.path.join(PROPS_DIR, "guide_booklet.glb"))


def build_museum_pedestal():
    """White-and-gold museum display pedestal inspired by reference video 3!"""
    clear_scene()
    mat_marble = make_mat("MarbleWhite", (0.86, 0.83, 0.77, 1.0), roughness=0.28, coat=0.25)
    mat_gold = make_mat("BrushedGold", (0.86, 0.66, 0.18, 1.0), roughness=0.24, metallic=0.88, coat=0.2)
    mat_velvet = make_mat("VelvetPad", (0.12, 0.16, 0.32, 1.0), roughness=0.78, coat=0.0)
    mat_glass = make_mat("DisplayGlass", (0.88, 0.96, 1.0, 1.0), roughness=0.04, alpha=0.08, coat=0.6)

    # Stepped marble base + column + top capital
    bm_m = bmesh.new()
    add_beveled_box(bm_m, -0.44, 0.44, -0.44, 0.44, 0.0, 0.12, bevel_w=0.012, segments=2)
    add_beveled_box(bm_m, -0.34, 0.34, -0.34, 0.34, 0.12, 0.94, bevel_w=0.010, segments=2)
    add_beveled_box(bm_m, -0.42, 0.42, -0.42, 0.42, 0.94, 1.04, bevel_w=0.012, segments=2)
    obj_m = finalize_mesh_obj("PedestalMarble", bm_m, mat_marble)

    # Gold trim bands & front brass nameplate
    bm_g = bmesh.new()
    add_beveled_box(bm_g, -0.37, 0.37, -0.37, 0.37, 0.115, 0.155, bevel_w=0.005, segments=2)
    add_beveled_box(bm_g, -0.43, 0.43, -0.43, 0.43, 0.935, 0.970, bevel_w=0.005, segments=2)
    add_beveled_box(bm_g, -0.20, 0.20, -0.365, -0.335, 0.66, 0.80, bevel_w=0.004, segments=2)
    obj_g = finalize_mesh_obj("PedestalGold", bm_g, mat_gold)

    # Velvet pad on top (Z = 1.04 -> 1.06)
    bm_v = bmesh.new()
    add_beveled_box(bm_v, -0.35, 0.35, -0.35, 0.35, 1.04, 1.062, bevel_w=0.006, segments=2)
    obj_v = finalize_mesh_obj("PedestalVelvet", bm_v, mat_velvet)

    # Glass display cube frame (thin gold corner rails + subtle glass panes)
    bm_gl = bmesh.new()
    # Hollow glass box open at bottom, sits from Z=1.06 to Z=1.68
    t = 0.008
    s = 0.34
    h0, h1 = 1.06, 1.66
    add_beveled_box(bm_gl, -s, s, -s, -s + t, h0, h1, bevel_w=0.001, segments=1)
    add_beveled_box(bm_gl, -s, s, s - t, s, h0, h1, bevel_w=0.001, segments=1)
    add_beveled_box(bm_gl, -s, -s + t, -s, s, h0, h1, bevel_w=0.001, segments=1)
    add_beveled_box(bm_gl, s - t, s, -s, s, h0, h1, bevel_w=0.001, segments=1)
    add_beveled_box(bm_gl, -s, s, -s, s, h1 - t, h1, bevel_w=0.001, segments=1)
    obj_gl = finalize_mesh_obj("PedestalGlass", bm_gl, mat_glass)

    export_glb([obj_m, obj_g, obj_v, obj_gl], os.path.join(PROPS_DIR, "museum_pedestal.glb"))


def build_gacha_machine():
    """Chunky LEGO-inspired Lucky Brick Set Roller / Capsule Dispenser Machine!"""
    clear_scene()
    mat_red = make_mat("GachaRed", (0.88, 0.18, 0.16, 1.0), roughness=0.22, coat=0.4)
    mat_gold = make_mat("GachaGold", (0.96, 0.76, 0.18, 1.0), roughness=0.24, metallic=0.82, coat=0.25)
    mat_glass = make_mat("GachaGlass", (0.92, 0.97, 1.0, 1.0), roughness=0.06, alpha=0.24, coat=0.7)
    mat_dark = make_mat("GachaDark", (0.14, 0.15, 0.20, 1.0), roughness=0.35, metallic=0.3)

    # Lower cabinet body with giant decorative LEGO studs on its top crown!
    bm_r = bmesh.new()
    add_beveled_box(bm_r, -0.42, 0.42, -0.42, 0.42, 0.0, 0.96, bevel_w=0.018, segments=3)
    # Top cap above glass globe
    add_beveled_box(bm_r, -0.44, 0.44, -0.44, 0.44, 1.64, 1.80, bevel_w=0.016, segments=3)
    # Giant decorative studs on top!
    for ix in (-0.20, 0.20):
        for iy in (-0.20, 0.20):
            bmesh.ops.create_cone(
                bm_r, cap_ends=True, segments=24, radius1=0.11, radius2=0.105, depth=0.075,
                matrix=Matrix.Translation(Vector((ix, iy, 1.837)))
            )
    obj_r = finalize_mesh_obj("GachaBody", bm_r, mat_red)

    # Gold trim, coin plate, and crank handle on front (-Y)
    bm_g = bmesh.new()
    add_beveled_box(bm_g, -0.45, 0.45, -0.45, 0.45, 0.94, 1.00, bevel_w=0.008, segments=2)
    add_beveled_box(bm_g, -0.45, 0.45, -0.45, 0.45, 1.60, 1.66, bevel_w=0.008, segments=2)
    # Crank dial + bar
    bmesh.ops.create_cone(
        bm_g, cap_ends=True, segments=24, radius1=0.10, radius2=0.10, depth=0.04,
        matrix=Matrix.Translation(Vector((0.0, -0.44, 0.68))) @ Matrix.Rotation(math.radians(90), 4, 'X')
    )
    add_beveled_box(bm_g, -0.14, 0.14, -0.50, -0.45, 0.645, 0.715, bevel_w=0.008, segments=2)
    obj_g = finalize_mesh_obj("GachaGold", bm_g, mat_gold)

    # Dispenser chute on front lower
    bm_d = bmesh.new()
    add_beveled_box(bm_d, -0.18, 0.18, -0.45, -0.36, 0.20, 0.44, bevel_w=0.010, segments=2)
    obj_d = finalize_mesh_obj("GachaChute", bm_d, mat_dark)

    # Glass display cylinder housing colorful mystery mini-bricks
    bm_gl = bmesh.new()
    bmesh.ops.create_cone(
        bm_gl, cap_ends=True, segments=32, radius1=0.38, radius2=0.38, depth=0.62,
        matrix=Matrix.Translation(Vector((0.0, 0.0, 1.30)))
    )
    for f in bm_gl.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True
    obj_gl = finalize_mesh_obj("GachaGlobe", bm_gl, mat_glass)

    # Colorful mini capsules inside globe
    cap_colors = [
        ("CapBlue", (0.16, 0.52, 0.96, 1.0), (-0.14, -0.10, 1.12)),
        ("CapGold", (0.98, 0.80, 0.14, 1.0), (0.14, -0.06, 1.12)),
        ("CapGreen", (0.18, 0.78, 0.34, 1.0), (0.0, 0.15, 1.12)),
        ("CapPurple", (0.64, 0.26, 0.92, 1.0), (-0.08, 0.04, 1.28)),
        ("CapPink", (0.96, 0.34, 0.66, 1.0), (0.12, 0.08, 1.28)),
        ("CapCyan", (0.14, 0.82, 0.90, 1.0), (0.02, -0.12, 1.32)),
    ]
    cap_objs = []
    for cname, ccol, cpos in cap_colors:
        cm = make_mat(cname, ccol, roughness=0.20, coat=0.4)
        bmc = bmesh.new()
        bmesh.ops.create_uvsphere(bmc, u_segments=16, v_segments=10, radius=0.095, matrix=Matrix.Translation(Vector(cpos)))
        for f in bmc.faces:
            f.smooth = True
        cap_objs.append(finalize_mesh_obj(cname, bmc, cm))

    export_glb([obj_r, obj_g, obj_d, obj_gl] + cap_objs, os.path.join(PROPS_DIR, "gacha_machine.glb"))


def build_studio_bed():
    """Cozy modern oak platform bed with slatted headboard, plush quilted duvet, pillows & bedside nightstand lamp!"""
    clear_scene()
    mat_oak = make_mat("BedOak", (0.44, 0.27, 0.14, 1.0), roughness=0.45)
    mat_sheet = make_mat("BedSheet", (0.95, 0.93, 0.89, 1.0), roughness=0.82)
    mat_duvet = make_mat("BedDuvet", (0.18, 0.34, 0.56, 1.0), roughness=0.86)
    mat_throw = make_mat("BedThrow", (0.88, 0.58, 0.16, 1.0), roughness=0.85)
    mat_pillow = make_mat("BedPillow", (0.97, 0.95, 0.92, 1.0), roughness=0.84)
    mat_brass = make_mat("BedBrass", (0.86, 0.68, 0.24, 1.0), roughness=0.26, metallic=0.85)
    mat_shade = make_mat("LampShadeWarm", (0.98, 0.91, 0.76, 1.0), roughness=0.60)

    # Oak platform frame + 4 legs + slatted headboard (oriented head at -Y, foot at +Y, width X=1.36m, length Y=2.06m)
    bm_w = bmesh.new()
    add_beveled_box(bm_w, -0.68, 0.68, -1.03, 1.03, 0.18, 0.34, bevel_w=0.014, segments=2)
    # 4 sturdy corner feet
    for lx in (-0.60, 0.60):
        for ly in (-0.95, 0.95):
            add_beveled_box(bm_w, lx - 0.045, lx + 0.045, ly - 0.045, ly + 0.045, 0.0, 0.19, bevel_w=0.008, segments=2)
    # Tall modern oak headboard
    add_beveled_box(bm_w, -0.70, 0.70, -1.05, -0.96, 0.34, 1.08, bevel_w=0.015, segments=2)
    # Matching bedside nightstand right next to head (+X side)
    add_beveled_box(bm_w, 0.80, 1.28, -0.98, -0.52, 0.0, 0.54, bevel_w=0.012, segments=2)
    obj_w = finalize_mesh_obj("BedFrameOak", bm_w, mat_oak)

    # Thick cozy mattress
    bm_m = bmesh.new()
    add_beveled_box(bm_m, -0.63, 0.63, -0.94, 0.98, 0.34, 0.56, bevel_w=0.032, segments=3)
    obj_m = finalize_mesh_obj("BedMattress", bm_m, mat_sheet)

    # Plush navy quilted duvet draped over lower 72% of mattress
    bm_d = bmesh.new()
    add_beveled_box(bm_d, -0.66, 0.66, -0.34, 1.01, 0.36, 0.60, bevel_w=0.038, segments=3)
    obj_d = finalize_mesh_obj("BedDuvet", bm_d, mat_duvet)

    # Warm amber knit throw blanket folded across the foot of the bed
    bm_t = bmesh.new()
    add_beveled_box(bm_t, -0.675, 0.675, 0.54, 0.96, 0.38, 0.625, bevel_w=0.028, segments=3)
    obj_t = finalize_mesh_obj("BedThrow", bm_t, mat_throw)

    # Two soft rounded pillows propped against the headboard
    bm_p = bmesh.new()
    add_beveled_box(bm_p, -0.56, -0.04, -0.90, -0.46, 0.55, 0.72, bevel_w=0.048, segments=3)
    add_beveled_box(bm_p, 0.04, 0.56, -0.90, -0.46, 0.55, 0.72, bevel_w=0.048, segments=3)
    obj_p = finalize_mesh_obj("BedPillows", bm_p, mat_pillow)

    # Brass bedside lamp base & warm linen shade on nightstand
    bm_b = bmesh.new()
    bmesh.ops.create_cone(bm_b, cap_ends=True, segments=24, radius1=0.07, radius2=0.045, depth=0.22,
                          matrix=Matrix.Translation(Vector((1.04, -0.75, 0.65))))
    # Drawer pull handle
    add_beveled_box(bm_b, 0.97, 1.11, -0.525, -0.495, 0.36, 0.39, bevel_w=0.004, segments=1)
    obj_b = finalize_mesh_obj("BedLampBrass", bm_b, mat_brass)

    bm_s = bmesh.new()
    bmesh.ops.create_cone(bm_s, cap_ends=True, segments=28, radius1=0.125, radius2=0.085, depth=0.19,
                          matrix=Matrix.Translation(Vector((1.04, -0.75, 0.83))))
    for f in bm_s.faces:
        if abs(f.normal.z) < 0.5:
            f.smooth = True
    obj_s = finalize_mesh_obj("BedLampShade", bm_s, mat_shade)

    export_glb([obj_w, obj_m, obj_d, obj_t, obj_p, obj_b, obj_s], os.path.join(PROPS_DIR, "studio_bed.glb"))


def build_bookshelf():
    """Tall walnut studio bookshelf packed with colorful LEGO encyclopedias, art books, and collectible boxes!"""
    clear_scene()
    mat_wood = make_mat("ShelfWalnut", (0.36, 0.22, 0.11, 1.0), roughness=0.44)
    mat_back = make_mat("ShelfBack", (0.24, 0.15, 0.08, 1.0), roughness=0.58)
    book_palette = [
        ("BookRed", (0.78, 0.16, 0.18, 1.0)),
        ("BookBlue", (0.15, 0.36, 0.72, 1.0)),
        ("BookAmber", (0.90, 0.62, 0.12, 1.0)),
        ("BookGreen", (0.16, 0.54, 0.28, 1.0)),
        ("BookCream", (0.90, 0.86, 0.76, 1.0)),
        ("BookTeal", (0.10, 0.52, 0.54, 1.0)),
    ]
    book_mats = [make_mat(n, c, roughness=0.42) for n, c in book_palette]

    # Cabinet outer walls & 5 shelf boards (W=1.32m, D=0.38m, H=2.04m, front faces +Y in Blender -> -Z in Godot)
    bm = bmesh.new()
    add_beveled_box(bm, -0.66, -0.61, -0.19, 0.19, 0.0, 2.04, bevel_w=0.008, segments=2)
    add_beveled_box(bm, 0.61, 0.66, -0.19, 0.19, 0.0, 2.04, bevel_w=0.008, segments=2)
    for sz in (0.04, 0.44, 0.84, 1.24, 1.64, 2.01):
        add_beveled_box(bm, -0.64, 0.64, -0.19, 0.19, sz - 0.025, sz + 0.025, bevel_w=0.006, segments=2)
    obj_frame = finalize_mesh_obj("BookshelfFrame", bm, mat_wood)

    bm_bk = bmesh.new()
    add_beveled_box(bm_bk, -0.62, 0.62, -0.19, -0.15, 0.04, 2.00, bevel_w=0.004, segments=1)
    obj_bk = finalize_mesh_obj("BookshelfBack", bm_bk, mat_back)

    # Populate 4 shelf rows with varied colorful hardcover books!
    objs = [obj_frame, obj_bk]
    row_bms = [bmesh.new() for _ in book_mats]
    idx = 0
    for row_i, base_z in enumerate((0.465, 0.865, 1.265, 1.665)):
        cur_x = -0.56
        while cur_x < 0.48:
            # Leave occasional stylish display gaps
            if (idx + row_i) % 7 == 5:
                cur_x += 0.16
                idx += 1
                continue
            bw = 0.036 + (idx % 3) * 0.014
            bh = 0.24 + ((idx * 5 + row_i * 3) % 5) * 0.022
            bd = 0.22 + (idx % 2) * 0.04
            m_i = (idx + row_i * 2) % len(book_mats)
            add_beveled_box(row_bms[m_i], cur_x, cur_x + bw, -0.13, -0.13 + bd, base_z, base_z + bh, bevel_w=0.003, segments=1)
            cur_x += bw + 0.005
            idx += 1
    # Horizontal stacked art books on bottom shelf
    for k in range(3):
        add_beveled_box(row_bms[k % len(book_mats)], -0.45, -0.05, -0.11, 0.14, 0.065 + k * 0.046, 0.108 + k * 0.046, bevel_w=0.004, segments=1)
        add_beveled_box(row_bms[(k + 2) % len(book_mats)], 0.08, 0.48, -0.11, 0.14, 0.065 + k * 0.046, 0.108 + k * 0.046, bevel_w=0.004, segments=1)

    for m_i, bbm in enumerate(row_bms):
        objs.append(finalize_mesh_obj(f"Books_{m_i}", bbm, book_mats[m_i]))

    export_glb(objs, os.path.join(PROPS_DIR, "bookshelf.glb"))


def build_studio_radio():
    """Retro walnut & brass tabletop studio radio + cozy coffee side table + stacked reference books!"""
    clear_scene()
    mat_wood = make_mat("RadioWalnut", (0.42, 0.24, 0.12, 1.0), roughness=0.38, coat=0.22)
    mat_face = make_mat("RadioCream", (0.93, 0.90, 0.83, 1.0), roughness=0.45)
    mat_grille = make_mat("RadioGrille", (0.16, 0.15, 0.14, 1.0), roughness=0.65)
    mat_brass = make_mat("RadioBrass", (0.90, 0.72, 0.24, 1.0), roughness=0.20, metallic=0.88)
    mat_dial = make_mat("RadioDialGlow", (0.98, 0.74, 0.26, 1.0), roughness=0.18)

    bm_w = bmesh.new()
    add_beveled_box(bm_w, -0.22, 0.22, -0.11, 0.11, 0.0, 0.24, bevel_w=0.016, segments=3)
    obj_w = finalize_mesh_obj("RadioBody", bm_w, mat_wood)

    bm_f = bmesh.new()
    add_beveled_box(bm_f, -0.195, 0.195, -0.116, -0.095, 0.025, 0.215, bevel_w=0.008, segments=2)
    obj_f = finalize_mesh_obj("RadioFace", bm_f, mat_face)

    bm_g = bmesh.new()
    add_beveled_box(bm_g, -0.175, 0.035, -0.122, -0.110, 0.045, 0.195, bevel_w=0.004, segments=1)
    obj_g = finalize_mesh_obj("RadioSpeaker", bm_g, mat_grille)

    bm_d = bmesh.new()
    add_beveled_box(bm_d, 0.06, 0.175, -0.122, -0.110, 0.13, 0.19, bevel_w=0.004, segments=1)
    obj_d = finalize_mesh_obj("RadioDial", bm_d, mat_dial)

    bm_b = bmesh.new()
    for kx in (0.088, 0.148):
        bmesh.ops.create_cone(bm_b, cap_ends=True, segments=20, radius1=0.022, radius2=0.020, depth=0.022,
                              matrix=Matrix.Translation(Vector((kx, -0.126, 0.078))) @ Matrix.Rotation(math.radians(90), 4, 'X'))
    # Telescopic brass antenna
    bmesh.ops.create_cone(bm_b, cap_ends=True, segments=12, radius1=0.005, radius2=0.003, depth=0.34,
                          matrix=Matrix.Translation(Vector((0.15, 0.04, 0.39))) @ Matrix.Rotation(math.radians(-16), 4, 'Y'))
    obj_b = finalize_mesh_obj("RadioKnobs", bm_b, mat_brass)

    export_glb([obj_w, obj_f, obj_g, obj_d, obj_b], os.path.join(PROPS_DIR, "studio_radio.glb"))


def build_museum_podium():
    """Elegant marble & brass Museum Curator Podium with angled nameplate plaque for renaming the Museum!"""
    clear_scene()
    mat_marble = make_mat("PodiumMarble", (0.94, 0.92, 0.88, 1.0), roughness=0.22, coat=0.35)
    mat_gold = make_mat("PodiumBrass", (0.92, 0.72, 0.22, 1.0), roughness=0.20, metallic=0.88)
    mat_slate = make_mat("PodiumSlate", (0.11, 0.11, 0.12, 1.0), roughness=0.32, coat=0.30)

    bm_m = bmesh.new()
    add_beveled_box(bm_m, -0.34, 0.34, -0.26, 0.26, 0.0, 0.10, bevel_w=0.012, segments=2)
    add_beveled_box(bm_m, -0.22, 0.22, -0.18, 0.18, 0.10, 1.02, bevel_w=0.014, segments=2)
    obj_m = finalize_mesh_obj("PodiumBase", bm_m, mat_marble)

    bm_g = bmesh.new()
    add_beveled_box(bm_g, -0.36, 0.36, -0.28, 0.28, 0.08, 0.12, bevel_w=0.008, segments=2)
    add_beveled_box(bm_g, -0.34, 0.34, -0.24, 0.24, 1.01, 1.06, bevel_w=0.008, segments=2)
    obj_g = finalize_mesh_obj("PodiumTrim", bm_g, mat_gold)

    # Sloped reading plaque lectern on top
    bm_s = bmesh.new()
    add_beveled_box(bm_s, -0.30, 0.30, -0.19, 0.19, 0.0, 0.032, bevel_w=0.006, segments=2)
    bmesh.ops.rotate(bm_s, verts=bm_s.verts, cent=Vector((0.0, 0.0, 0.0)), matrix=Matrix.Rotation(math.radians(24.0), 3, 'X'))
    bmesh.ops.translate(bm_s, verts=bm_s.verts, vec=Vector((0.0, 0.0, 1.10)))
    obj_s = finalize_mesh_obj("PodiumPlaque", bm_s, mat_slate)

    export_glb([obj_m, obj_g, obj_s], os.path.join(PROPS_DIR, "museum_podium.glb"))


def main():
    print("=== Generating Lego For Life Brick Kit ===")
    # Standard Plates
    build_rect_brick("plate_4x4", 4, 4, 1, has_studs=True)
    build_rect_brick("plate_2x4", 2, 4, 1, has_studs=True)
    build_rect_brick("plate_2x2", 2, 2, 1, has_studs=True)
    build_rect_brick("plate_1x4", 1, 4, 1, has_studs=True)
    build_rect_brick("plate_1x2", 1, 2, 1, has_studs=True)
    build_rect_brick("plate_1x1", 1, 1, 1, has_studs=True)
    build_round_plate_2x2("plate_round_2x2")

    # Standard Bricks
    build_rect_brick("brick_2x4", 2, 4, 3, has_studs=True)
    build_rect_brick("brick_2x2", 2, 2, 3, has_studs=True)
    build_rect_brick("brick_1x3", 1, 3, 3, has_studs=True)
    build_rect_brick("brick_1x2", 1, 2, 3, has_studs=True)
    build_rect_brick("brick_1x1", 1, 1, 3, has_studs=True)
    build_rect_brick("brick_1x1_snot", 1, 1, 3, has_studs=True, snot_front=True)

    # Slopes & Curved Bricks
    build_slope("slope_1x2", 1, 2, 3, has_top_studs=True)
    build_slope("slope_2x2", 2, 2, 3, has_top_studs=True)
    build_slope("slope_1x1_cheese", 1, 1, 2, has_top_studs=False, nose_h=0.005)
    build_inverted_slope_1x2("slope_inv_1x2", sx=1)
    build_curved_slope_1x2("slope_curved_1x2", sx=1, plates=2)

    # Tiles & Cylinders
    build_eye_tile("tile_round_1x1_eye")
    build_rect_brick("tile_1x2", 1, 2, 1, has_studs=False)
    build_rect_brick("tile_2x2", 2, 2, 1, has_studs=False)
    build_rect_brick("brick_2x3", 2, 3, 3, has_studs=True)
    build_cylinder_1x1("cylinder_1x1", plates=3)

    # Specialized Vehicle, Space & Architectural Elements (Top 100 Sets!)
    build_wheel_tire("wheel_tire_1x2")
    build_windshield_2x2("windshield_2x2")
    build_arch_1x3("arch_1x3")
    build_cone("cone_1x1", 1, 3, 0.42, True)
    build_cone("cone_2x2", 2, 4, 0.34, True)
    build_dish_2x2("dish_2x2")
    build_wing_wedge_2x3("wing_wedge_2x3")
    build_round_plate_1x1("plate_round_1x1")

    # Wave 2 & Master Complex Elements (Ninjago, Trains, Bridges, Giant Ships & 20 Ultra-Complex Sets!)
    build_rect_brick("plate_2x6", 2, 6, 1, has_studs=True)
    build_rect_brick("plate_4x6", 4, 6, 1, has_studs=True)
    build_rect_brick("brick_1x4", 1, 4, 3, has_studs=True)
    build_slope("slope_2x3", 2, 3, 3, has_top_studs=True)
    build_tile_grille_1x2("tile_grille_1x2")
    build_round_plate_4x4("plate_round_4x4")
    build_arch_1x4("arch_1x4")
    build_blade_horn_1x2("blade_horn_1x2")

    print("=== Generating Lego For Life Environment Props ===")
    build_organizer_tray()
    build_ipad_tablet()
    build_potted_plant()
    build_lego_box()
    build_polybag()
    build_guide_booklet()
    build_museum_pedestal()
    build_gacha_machine()
    build_studio_bed()
    build_bookshelf()
    build_studio_radio()
    build_museum_podium()
    print("=== ALL ASSETS GENERATED SUCCESSFULLY ===")


if __name__ == "__main__":
    main()
