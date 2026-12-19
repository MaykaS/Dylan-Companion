"""Offline checks for the Blender GLB. Uses only the Python standard library."""
import hashlib
import json
import struct
import unittest
from pathlib import Path

ASSET = Path(__file__).resolve().parents[1] / "app/assets/dylan.glb"


class Appearance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        data = ASSET.read_bytes()
        size = struct.unpack_from("<I", data, 12)[0]
        cls.doc = json.loads(data[20:20+size])
        cls.buffer = memoryview(data)[28+size:]
        cls.meshes = {m["name"]: m["primitives"][0] for m in cls.doc["meshes"]}

    def attribute(self, index, size):
        accessor = self.doc["accessors"][index]
        view = self.doc["bufferViews"][accessor["bufferView"]]
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        stride = view.get("byteStride", size)
        for i in range(accessor["count"]):
            offset = start + i*stride
            yield self.buffer[offset:offset+size]

    def test_plume(self):
        # Bind-space positions from the owner-approved tail in e728a62.
        expected = {
            "Plume": "ac6da4a1db91ee17f16dd16b70689bb1efe34ff93526478e28effc30e0cbe999",
            "Guard hairs": "8d8f14361442053bd1a5f36aaaa0e7ac0fa16522f553554d677006c6d9d1f596",
        }
        joints = self.doc["skins"][0]["joints"]
        tail = {i for i, j in enumerate(joints) if self.doc["nodes"][j]["name"].startswith("Tail")}
        for name, reference in expected.items():
            attrs = self.meshes[name]["attributes"]
            ids = attrs["JOINTS_0"]
            width = {5121: 1, 5123: 2}[self.doc["accessors"][ids]["componentType"]]
            digest = hashlib.sha256()
            for bones, pos in zip(self.attribute(ids, 4*width), self.attribute(attrs["POSITION"], 12)):
                if int.from_bytes(bones[:width], "little") in tail:
                    digest.update(pos)
            self.assertEqual(digest.hexdigest(), reference, name)

    def test_portrait_projection(self):
        for prefix, count in [("Dylan coat", 1), ("Fold", 2), ("Brown eye", 2), ("Nose", 1)]:
            parts = [m for n, m in self.meshes.items() if n.startswith(prefix)]
            self.assertEqual(len(parts), count, prefix)
            for part in parts:
                attrs = part["attributes"]
                for channel in ("TEXCOORD_0", "TEXCOORD_1"):
                    uv = self.doc["accessors"][attrs[channel]]
                    self.assertEqual(uv["type"], "VEC2")
                    self.assertEqual(uv["count"], self.doc["accessors"][attrs["POSITION"]]["count"])
        atlas = ASSET.with_name("markings.png").read_bytes()
        self.assertEqual(struct.unpack_from(">II", atlas, 16), (512, 512))
        self.assertFalse(self.doc.get("images"))

    def test_dental_arch(self):
        joints = self.doc["skins"][0]["joints"]
        for prefix, count in [("Incisor", 6), ("Canine", 2), ("Gingiva", 4), ("Tongue", 2)]:
            parts = [m for n, m in self.meshes.items() if n.startswith(prefix)]
            self.assertEqual(len(parts), count, prefix)
            for part in parts:
                ids = part["attributes"]["JOINTS_0"]
                width = {5121: 1, 5123: 2}[self.doc["accessors"][ids]["componentType"]]
                bones = {int.from_bytes(b[:width], "little") for b in self.attribute(ids, 4*width)}
                self.assertEqual({self.doc["nodes"][joints[b]]["name"] for b in bones}, {"Jaw"})

    def test_material_inputs(self):
        self.assertIn("TEXCOORD_0", self.meshes["Guard hairs"]["attributes"])
        uv = self.meshes["Guard hairs"]["attributes"]["TEXCOORD_1"]
        # A negative X exempts only the approved plume from the coat shader.
        self.assertEqual(sum(struct.unpack_from("<f", v)[0] < 0 for v in self.attribute(uv, 8)), 37086)
        eyes = [m for n, m in self.meshes.items() if n.startswith("Brown eye")]
        self.assertEqual(len(eyes), 2)
        for eye in eyes:
            self.assertIn("COLOR_0", eye["attributes"])
        self.assertEqual(sum(n.startswith("Nail") for n in self.meshes), 16)


if __name__ == "__main__":
    unittest.main()
