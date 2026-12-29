"""Validate the two original elephant rook GLBs without loading a renderer."""
from pathlib import Path
import json
import math
import struct

ROOT = Path(__file__).resolve().parent.parent
FORMATS = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def inspect(path):
    raw = path.read_bytes()
    assert raw[:4] == b"glTF"
    n, tag = struct.unpack_from("<I4s", raw, 12)
    assert tag == b"JSON"
    model = json.loads(raw[20:20+n])
    length, tag = struct.unpack_from("<I4s", raw, 20+n)
    assert tag == b"BIN\0"
    blob = raw[28+n:28+n+length]

    def accessor(index):
        a = model["accessors"][index]
        view = model["bufferViews"][a["bufferView"]]
        fmt = "<" + FORMATS[a["componentType"]] * COMPONENTS[a["type"]]
        size = struct.calcsize(fmt)
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", size)
        return [struct.unpack_from(fmt, blob, start + i*stride) for i in range(a["count"])]

    primitives = [p for m in model["meshes"] for p in m["primitives"]]
    lo = [math.inf]*3
    hi = [-math.inf]*3
    triangles = 0
    geometry = []
    roof_normals = []
    for p in primitives:
        pos = accessor(p["attributes"]["POSITION"])
        norm = accessor(p["attributes"]["NORMAL"])
        indices = [v[0] for v in accessor(p["indices"])]
        assert len(pos) == len(norm) and len(indices)%3 == 0
        triangles += len(indices)//3
        for vertex, normal in zip(pos, norm):
            for i in range(3):
                lo[i] = min(lo[i], vertex[i])
                hi[i] = max(hi[i], vertex[i])
            x,y,z = vertex
            expected = 1.055 + .10*math.sin((x+.185)/.37*math.pi)
            if abs(y-expected)<.001 and (abs(z-.167)<.001 or abs(z+.227)<.001):
                roof_normals.append(normal[1])
        for i in range(0,len(indices),3):
            aa,bb,cc = [pos[k] for k in indices[i:i+3]]
            e = [bb[k]-aa[k] for k in range(3)]
            f = [cc[k]-aa[k] for k in range(3)]
            face = (e[1]*f[2]-e[2]*f[1],e[2]*f[0]-e[0]*f[2],e[0]*f[1]-e[1]*f[0])
            mean = [sum(norm[k][j] for k in indices[i:i+3])/3 for j in range(3)]
            assert sum(a*b for a,b in zip(face,mean)) >= -1e-8, (path.name,i)
        geometry.append((pos,norm,indices))
    assert 0 < triangles <= 3500 and len(primitives) <= 7
    # Original base footprint stays stable; trunk overhang is shorter than
    # the previous maximum 0.568. Roof cannot encroach on the king height.
    assert abs(lo[0]+.39)<.001 and abs(hi[0]-.39)<.001
    assert abs(lo[1])<.001 and 1.15 < hi[1] < 1.23
    assert abs(lo[2]+.39)<.001 and .45 < hi[2] < .54
    assert len(roof_normals)>=16 and sum(roof_normals)/len(roof_normals)>.4
    print(path.name, triangles, "triangles,", len(primitives), "surfaces, bounds", lo, hi)
    return geometry


if __name__ == "__main__":
    ivory, bronze = [inspect(ROOT/"assets/figures/indian"/(side+"_rook.glb")) for side in ["ivory","bronze"]]
    assert ivory == bronze, "Faction geometry must match"
    print("ROYAL_ROOK_GEOMETRY_PASS equal geometry, capped bounds, normals and triangle budget")
