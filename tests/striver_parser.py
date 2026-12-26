"""Offline fixtures for typed, spoiler-free Striver practice pages."""

import ast
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import striver


class Practice(unittest.TestCase):
    def test_problem(self):
        description = "<p>Find a path → return costs.</p>"
        stream = f"aa:T{len(description.encode()):x},{description}" + json.dumps(
            {
                "initialProblemData": {
                    "problem": {
                        "id": "23",
                        "statement": "$aa",
                        "examples": [
                            {"content": "<p>Input: n = 2</p><p>Output: [0, 2]</p>"},
                            {"content": "Quiz", "isGamification": True},
                        ],
                        "constraints": "<li>n &lt; 10<sup>5</sup></li>",
                    }
                },
                "initialCodeData": {
                    "problemId": "23",
                    "problemSlug": "path",
                    "starterCodeByLanguage": {
                        "java": "class Solution { public int[] path(int n, List<List<Integer>> edges) {} }",
                        "python": "class Solution:\n    def path(self, n, edges):",
                        "javascript": "class Solution {\n    path(n, edges) {\n    }\n}",
                        "cpp": "class Solution { public: vector<int> path(int n, vector<vector<int>>& edges) {} };",
                    },
                },
            },
            separators=(",", ":"),
        )
        page = striver.practice(stream, "23")
        self.assertEqual(page["prompt"], "Find a path → return costs.")
        self.assertEqual(len(page["examples"]), 1)
        self.assertIn("n < 10^5", page["constraints"])
        code = page["starters"]
        self.assertIn("n: int, edges: list[list[int]]) -> list[int]", code["python"])
        ast.parse(code["python"])
        self.assertIn("@returns {number[]}", code["javascript"])
        self.assertIn("@param {number[][]} edges", code["javascript"])
        self.assertIn("vector<vector<int>>& edges", code["cpp"])
        with self.assertRaises(ValueError):
            striver.practice(stream, "24")

    def test_multiple_methods(self):
        starters = {
            "python": "class Box:\n    def __init__(self):\n    def put(self, v: int) -> None:\n    def get(self):",
            "java": "class Box {public void put(int v) {} public int get() {}}",
        }
        striver.annotate(starters)
        self.assertIn("def get(self) -> int:", starters["python"])
        self.assertEqual(starters["python"].count("pass"), 3)
        ast.parse(starters["python"])


if __name__ == "__main__":
    unittest.main()
