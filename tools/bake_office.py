"""Bake soft fluorescent and window light for the procedural office shell.

Run tools/office_lightmap.gd before this script and again with -- pack afterward.
Dependencies: numpy, scipy, embreex, rectpack. No Python dependency in game.
"""
import json
from pathlib import Path

import numpy as np
from embreex import mesh_construction, rtcore_scene
from rectpack import newPacker
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree


CACHE = Path(__file__).resolve().parents[1] / ".godot" / "office_bake"
SIZE = 2048
DENSITY = 16  # texels per metre
PAD = 2
layout = json.loads(CACHE.with_suffix(".json").read_text())
scene = rtcore_scene.EmbreeScene()
mesh = mesh_construction.TriangleMesh(
    scene, np.fromfile(CACHE.with_suffix(".triangles"), np.float32).reshape(-1, 3, 3))


def pack_boxes():
    # Each generated BoxMesh has its own UV2 unwrap. Keep the per-box transform
    # for LightmapGIData, including padding between neighbouring boxes.
    packer = newPacker(rotation=False)
    packer.add_bin(SIZE, SIZE)
    for path, faces in layout["charts"].items():
        # Recover the unwrap dimensions from UV edge lengths in world space.
        spans = []
        for _, corners in faces:
            delta = np.array(corners)[1:3] - corners[0]
            spans.append(np.linalg.norm(delta[:, 2:], axis=1) / np.diag(delta[:, :2]))
        width, height = np.ceil(np.median(spans, axis=0) * DENSITY).astype(int)
        packer.add_rect(width + 2*PAD, height + 2*PAD, path)
    packer.pack()
    rects = {name: [x+PAD, y+PAD, w-2*PAD, h-2*PAD]
             for _, x, y, w, h, name in packer.rect_list()}
    if len(rects) != len(layout["charts"]):
        raise ValueError("Atlas full; reduce DENSITY or increase SIZE")
    return rects


def samples(rects):
    positions, normals, regions = [], [], []
    start = 0
    for path, (x, y, w, h) in rects.items():
        for normal, corners in layout["charts"][path]:
            vertices = np.array(corners)
            uv = vertices[:, :2] * [w, h] + [x, y]
            origin, right, down = vertices[:3, 2:]
            if (origin[1] > 3.4 and normal[1] > 0) or (origin[1] < 0 and normal[1] < 0):
                continue  # unseen roof and building underside
            lo, hi = np.floor(uv[0]).astype(int), np.ceil(uv[3]).astype(int)
            sy, sx = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
            unit = ((np.column_stack([sx.ravel(), sy.ravel()]) + .5 - uv[0]) /
                    (uv[3] - uv[0])).clip(.001, .999)
            points = origin + unit[:, :1]*(right-origin) + unit[:, 1:]*(down-origin)
            positions.append(points.astype("f"))
            normals.append(np.broadcast_to(np.array(normal, "f"), points.shape))
            regions.append((slice(start, start+len(points)), lo, hi))
            start += len(points)
    return np.vstack(positions), np.vstack(normals), regions


def visible(origins, rays, distance):
    return scene.run(np.ascontiguousarray(origins, "f"), np.ascontiguousarray(rays, "f"),
                     dists=np.full(len(origins), distance, "f")) == -1


def illuminate(points, normals):
    positions = points + normals*.012
    tree = cKDTree(positions)
    light = np.zeros_like(points)
    # Low, occluded fill. The sun stays dynamic so it can cast moving shadows.
    for i in range(24):
        y = (i+.5)/12 - 1
        r = np.sqrt(1-y*y)
        d = np.array([r*np.cos(i*2.4), y, r*np.sin(i*2.4)], "f")
        rays = np.broadcast_to(d, positions.shape).copy()
        rays[(rays*normals).sum(axis=1) < 0] *= -1
        light += visible(positions, rays, 1.5)[:, None] * np.array([.071, .082, .075])/24

    def area_light(center, axis, across, direction, color, reach, tube):
        ids = np.array(tree.query_ball_point(center, reach), dtype=int)
        delta = center - positions[ids]
        distance = np.linalg.norm(delta, axis=1)
        unit = delta / np.maximum(.01, distance[:, None])
        facing = (unit * normals[ids]).sum(axis=1).clip(0)
        forward = -(unit * direction).sum(axis=1)
        # The reflector throws light down, with a little spill onto the ceiling.
        beam = forward.clip(0)**1.4 if tube else forward.clip(0)
        if tube:
            beam += .12 * (-forward).clip(0)
        power = facing * beam * (1-(distance/reach)**3)**2 / (distance**2 + .75)
        use = power > .0001
        coverage = np.zeros(use.sum(), "f")
        for i in range(12):
            offset = axis*((i+.5)/12-.5) + across*((i*.618) % 1-.5)
            coverage += visible(positions[ids[use]], delta[use]+offset, .998)
        light[ids[use]] += (power[use]*coverage/12)[:, None]*color

    for center, axis, tint, energy in layout["lamps"]:
        axis = np.array(axis, "f")
        down = np.array([0, -1, 0], "f")
        area_light(np.array(center, "f"), axis*1.18, np.cross(axis, down)*.18, down,
                   np.array(tint)*energy*3.9, 6.5, True)
    for center, normal in layout["windows"]:
        up = np.array([0, 1, 0], "f")
        area_light(np.array(center, "f") + np.array(normal)*.14, np.cross(normal, up)*1.4,
                   up*1.16, np.array(normal), np.array([2.2, 2.9, 3.8]), 5, False)
    return light


def bake():
    rects = pack_boxes()
    positions, normals, regions = samples(rects)
    print(f"Tracing {len(positions):,} surface samples", flush=True)
    light = illuminate(positions, normals)
    atlas = np.zeros((SIZE, SIZE, 3), dtype=np.float16)
    for indices, (x, y), (end_x, end_y) in regions:
        patch = light[indices].reshape(end_y-y, end_x-x, 3)
        patch = gaussian_filter(patch, (.65, .65, 0), mode="nearest")
        atlas[y-1:end_y+1, x-1:end_x+1] = np.pad(patch, ((1, 1), (1, 1), (0, 0)), mode="edge")
    atlas.tofile(CACHE.with_suffix(".rgbh"))
    rectangles = {name: [float(v)/SIZE for v in rect] for name, rect in rects.items()}
    CACHE.with_suffix(".atlas").write_text(json.dumps({"size_px": SIZE, "rectangles": rectangles}))


if __name__ == "__main__":
    bake()
