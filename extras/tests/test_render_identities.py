"""Check that public CAN templates render only into a temporary payload."""

import importlib.util
from pathlib import Path
import shutil
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "config/scripts/render-identities.py"
spec = importlib.util.spec_from_file_location("render_identities", SCRIPT)
renderer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(renderer)


class RenderIdentitiesTests(unittest.TestCase):
    def test_renders_every_public_template(self):
        values = {key: f"{index:012x}" for index, key in enumerate(renderer.LIVE_FILES, 1)}
        with tempfile.TemporaryDirectory(prefix="voron-identity-test-") as temp:
            payload = Path(temp)
            for relative in renderer.FILES:
                target = payload / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(ROOT / "config" / relative, target)
            renderer.validate(values)
            renderer.render(payload, values)
            for relative, keys in renderer.FILES.items():
                content = (payload / relative).read_text(encoding="utf-8")
                self.assertNotIn("@VORON_CAN_", content)
                for key in keys:
                    self.assertIn(f"canbus_uuid: {values[key]}", content)
        self.assertIn("@VORON_CAN_MAIN@", (ROOT / "config/Printer-Setup/hardware.cfg").read_text())

    def test_rejects_duplicate_and_bad_values(self):
        values = {key: f"{index:012x}" for index, key in enumerate(renderer.LIVE_FILES, 1)}
        values["T0"] = values["MAIN"]
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            renderer.validate(values)
        values["T0"] = "not-a-can-id"
        with self.assertRaisesRegex(ValueError, "12 hexadecimal"):
            renderer.validate(values)


if __name__ == "__main__":
    unittest.main()
