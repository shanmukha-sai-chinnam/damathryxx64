import json
import unittest
from unittest.mock import patch

import server


class TestMcpServerTypesafe(unittest.TestCase):
    def test_tools_list_includes_all_five_primitives(self):
        names = [t["name"] for t in server.TOOLS]
        self.assertEqual(
            names,
            [
                "typesafe_evaluate",
                "typesafe_noul",
                "typesafe_choice",
                "typesafe_score",
                "typesafe_box",
            ],
        )

    def test_noul_long_context_sets_header(self):
        with patch.object(
            server,
            "call_typesafe_api",
            return_value={"model": "jev-1.16.0", "answers": {"judgment": {"noul": 0.91}}, "usage": {}},
        ) as mock_api:
            out = json.loads(
                server.handle_tool_call(
                    "typesafe_noul",
                    {
                        "state": "sample",
                        "instructions": "Is it valid?",
                        "model": "jev-1.16.0",
                        "long_context": True,
                    },
                )
            )
        self.assertTrue(out["verdict"])
        self.assertEqual(out["model"], "jev-1.16.0")
        mock_api.assert_called_once()
        _, kwargs = mock_api.call_args
        self.assertFalse(kwargs["danger_images"])
        self.assertTrue(kwargs["danger_long_context"])

    def test_box_requires_assets_and_enables_images_header(self):
        with self.assertRaises(ValueError):
            server.handle_tool_call("typesafe_box", {"state": "img", "instructions": "find box"})

        with patch.object(
            server,
            "call_typesafe_api",
            return_value={
                "model": "jev-1.16.0",
                "answers": {"location": {"box": {"top": 0.1, "bottom": 0.5, "left": 0.2, "right": 0.8}, "confidence": 0.9}},
                "usage": {},
            },
        ) as mock_api:
            out = json.loads(
                server.handle_tool_call(
                    "typesafe_box",
                    {
                        "state": "img",
                        "instructions": "locate target",
                        "assets": {"img": {"type": "image", "format": "png", "data_base64": "AAA="}},
                    },
                )
            )
        self.assertEqual(out["box"]["right"], 0.8)
        _, kwargs = mock_api.call_args
        self.assertTrue(kwargs["danger_images"])


if __name__ == "__main__":
    unittest.main()
