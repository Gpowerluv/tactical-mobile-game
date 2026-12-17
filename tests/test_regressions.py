import contextlib
import importlib
import io
import json
import math
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from game_engine import TacticalOperator
from scenes.map_manager import MapManager
from systems.advanced_ballistics import AdvancedBallistics
from systems.command_interface import SquadCommandInterface
from update_repo import validate_repository
import cache_manager
import onboard


class RegressionTests(unittest.TestCase):
    def test_repository_validation(self):
        self.assertEqual(validate_repository(), [])

    def test_json_configs(self):
        for path in (Path(__file__).resolve().parents[1] / "configs").glob("*.json"):
            self.assertIsInstance(json.loads(path.read_text()), dict)

    def test_imports_have_no_side_effects(self):
        for name in ["game_engine", "push_to_github", "onboard", "update_repo"]:
            with self.subTest(name=name), patch("subprocess.run") as run, patch("urllib.request.urlopen") as network:
                output = io.StringIO()
                with contextlib.redirect_stdout(output):
                    importlib.reload(importlib.import_module(name))
                run.assert_not_called()
                network.assert_not_called()
                self.assertEqual(output.getvalue(), "")

    def test_nearest_cover_uses_z(self):
        manager = MapManager()
        manager.register_cover_node((0, 0, 100))
        expected = manager.register_cover_node((1, 0, 0))
        self.assertIs(manager.get_nearest_cover((0, 0, 0)), expected)
        expected["occupied"] = True
        self.assertEqual(manager.get_nearest_cover((0, 0, 0))["pos"], (0, 0, 100))

    def test_no_cover(self):
        self.assertIsNone(MapManager().get_nearest_cover((0, 0, 0)))

    def test_invalid_weights(self):
        operator = TacticalOperator("test")
        for weight in [-1, math.inf, math.nan]:
            with self.assertRaises(ValueError):
                operator.equip("gear", weight)

    def test_replace_item_capacity(self):
        operator = TacticalOperator("test", capacity=10)
        with contextlib.redirect_stdout(io.StringIO()):
            operator.equip("gear", 8)
            operator.equip("gear", 9)
        self.assertEqual(operator.inventory, {"gear": 9})

    def test_over_capacity_rejected(self):
        operator = TacticalOperator("test", capacity=10)
        with contextlib.redirect_stdout(io.StringIO()):
            operator.equip("gear", 11)
        self.assertEqual(operator.inventory, {})

    def test_ballistics_validation(self):
        for args in [(0, 0, 0, 100, 0), (100, 0, 0, -1, 0), (100, 0, 0, 100, 90), (math.inf, 0, 0, 1, 0)]:
            with self.assertRaises(ValueError):
                AdvancedBallistics().calculate_trajectory(*args)

    def test_ballistics_zeroing(self):
        engine = AdvancedBallistics()
        self.assertEqual(engine.calculate_trajectory(100, 100, 0, 100, 0)["drop_m"], 0)
        self.assertGreater(engine.calculate_trajectory(100, 0, 0, 100, 0)["drop_m"], 0)

    def test_command_contract(self):
        commander = SquadCommandInterface()
        for order in ["MOVE", "HOLD", "BOUND", "FIRE_AT_WILL"]:
            self.assertEqual(commander.issue_order("alpha", order, (0, 0))["order"], order)
        with self.assertRaises(ValueError):
            commander.issue_order("alpha", "UNKNOWN", (0, 0))

    def test_onboarding_requires_confirmation(self):
        with patch("urllib.request.urlopen") as request:
            with self.assertRaises(ValueError):
                onboard.onboard_developer("example")
            request.assert_not_called()

    def test_onboarding_requires_environment_credential(self):
        with patch.dict("os.environ", {}, clear=True), self.assertRaises(ValueError):
            onboard.onboard_developer("example", confirm=True)

    def test_cache_roundtrip_and_corruption(self):
        with tempfile.TemporaryDirectory() as folder, patch.object(cache_manager, "CACHE_FILE", str(Path(folder) / "cache.json")):
            self.assertEqual(cache_manager.load_cache(), {})
            cache_manager.save_cache({"a": 1})
            self.assertEqual(cache_manager.load_cache(), {"a": 1})
            Path(cache_manager.CACHE_FILE).write_text("broken")
            self.assertEqual(cache_manager.load_cache(), {})
