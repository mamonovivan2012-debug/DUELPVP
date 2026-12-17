import io, json, re, struct
import numpy as np
from PIL import Image
from scipy import ndimage

src = open('scripts/main.gd', encoding='utf-8').read()
block = src[src.index('const CHAR_TEXTURES'):src.index('const CHAR_NAMES')]
for i, path in enumerate(re.findall(r'res://([^"]+)', block)[:5]):
    im = Image.open(path).convert('RGBA')
    im = im.crop(im.getchannel('A').point(lambda a: 255 if a > 60 else 0).getbbox())
    W, H = im.size
    ny = 220
    nx = max(2, round(ny * W / H))
    alpha = np.array(im.getchannel('A').resize((nx, ny), Image.BOX))
    mask = np.pad(alpha > 70, 1)
    # vertex is inside only if all four neighbouring cells are solid, so the rim closes
    inner = mask[:-1, :-1] & mask[1:, :-1] & mask[:-1, 1:] & mask[1:, 1:]
    dist = ndimage.distance_transform_edt(inner)
    depth = ndimage.gaussian_filter(np.sqrt(dist), 1.2) * inner * 0.028
    pos, uv, idx, ids = [], [], [], {}
    def vert(x, y, side):
        key = (x, y, side if inner[y, x] else 0)
        if key not in ids:
            ids[key] = len(pos)
            pos.append(((x - nx / 2) / ny, 1 - y / ny, side * float(depth[y, x])))
            uv.append((x / nx, y / ny))
        return ids[key]
    for y in range(ny):
        for x in range(nx):
            if not mask[y + 1, x + 1]:
                continue
            for side in (1, -1):
                a, b, c, d = [vert(*p, side) for p in ((x, y), (x, y + 1), (x + 1, y + 1), (x + 1, y))]
                idx += [a, b, c, a, c, d] if side == 1 else [a, c, b, a, d, c]
    png = io.BytesIO()
    im.save(png, 'PNG', compress_level=1)
    P = np.array(pos, np.float32)
    chunks = [P.tobytes(), np.array(uv, np.float32).tobytes(), np.array(idx, np.uint32).tobytes(), png.getvalue()]
    blob, views = b'', []
    for c in chunks:
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(c)})
        blob += c + b'\0' * (-len(c) % 4)
    gltf = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2, "material": 0}]}],
        "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.12, "roughnessFactor": 0.78}, "alphaMode": "MASK", "alphaCutoff": 0.3, "doubleSided": True}],
        "textures": [{"source": 0}], "images": [{"bufferView": 3, "mimeType": "image/png"}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(P), "type": "VEC3", "min": P.min(0).tolist(), "max": P.max(0).tolist()},
            {"bufferView": 1, "componentType": 5126, "count": len(uv), "type": "VEC2"},
            {"bufferView": 2, "componentType": 5125, "count": len(idx), "type": "SCALAR"}],
        "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    j = json.dumps(gltf).encode()
    j += b' ' * (-len(j) % 4)
    with open(f'assets/models/hero{i}.glb', 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(blob)))
        f.write(struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(blob), b'BIN\0') + blob)
    print(i, path, len(pos), 'verts, depth', round(float(depth.max()), 3))
