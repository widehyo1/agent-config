"""record-feedback 패턴 상태 기계 검사. 임시 장부(AGENT_FEEDBACK_DB)에서 실제 명령으로 전이를 돌려 본다.

실행: python3 -I -m unittest ~/session-tools/tests/test_record_feedback_machine.py
"""
import importlib.machinery
import importlib.util
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOL = str(Path.home() / "session-tools" / "record-feedback")


def load_tool():
    loader = importlib.machinery.SourceFileLoader("rf", TOOL)
    spec = importlib.util.spec_from_loader("rf", loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


RF = load_tool()


class MachineTable(unittest.TestCase):
    def test_states_match_ledger_vocabulary(self):
        self.assertEqual(set(RF.PATTERN_MACHINE), set(RF.P_STATUSES))

    def test_every_target_is_a_known_state(self):
        for state, events in RF.PATTERN_MACHINE.items():
            for event, target in events.items():
                self.assertIn(target, RF.PATTERN_MACHINE, (state, event))

    def test_every_state_has_actions(self):
        for state in RF.PATTERN_MACHINE:
            self.assertTrue(RF.pattern_actions(state, 3))


class Transitions(unittest.TestCase):
    """임시 장부에서 실제 명령을 돌려 상태가 표와 같이 바뀌는지 본다."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, AGENT_FEEDBACK_DB=str(Path(self.tmp.name) / "fb.sqlite3"))

    def tearDown(self):
        self.tmp.cleanup()

    def run_rf(self, *args):
        r = subprocess.run([sys.executable, "-I", TOOL, *args], env=self.env,
                           capture_output=True, text=True, timeout=30)
        return r.returncode, r.stdout + r.stderr

    def state_of(self, pid):
        _, out = self.run_rf("status", str(pid))
        return out.split("[", 1)[1].split("]", 1)[0]

    def add(self, key, title=None):
        args = ["add", "--agent", "claude", "--session", "t", "--kind", "self_observed",
                "--category", "test", "--key", key, "--happened", "x", "--no-calls", "test"]
        if title:
            args += ["--title", title]
        code, out = self.run_rf(*args)
        self.assertEqual(code, 0, out)
        return int(out.split("패턴 #")[1].split()[0])

    def test_open_to_fixed_to_verified(self):
        pid = self.add("flow", "전이 검사")
        self.assertEqual(self.state_of(pid), "open")
        code, out = self.run_rf("resolve", str(pid), "--layer", "script", "--ref", "x.sh")
        self.assertEqual(code, 0, out)
        self.assertEqual(self.state_of(pid), "fixed_unverified")
        code, out = self.run_rf("verify", str(pid))
        self.assertEqual(code, 0, out)
        self.assertEqual(self.state_of(pid), "verified")

    def test_recurrence_reopens_fixed_pattern(self):
        pid = self.add("reopen", "재개 검사")
        self.run_rf("resolve", str(pid), "--layer", "script", "--ref", "x.sh")
        self.add("reopen")
        self.assertEqual(self.state_of(pid), "open")

    def test_wontfix_is_terminal_for_occurrences(self):
        pid = self.add("wf", "종결 검사")
        code, out = self.run_rf("resolve", str(pid), "--wontfix", "이유")
        self.assertEqual(code, 0, out)
        self.assertEqual(self.state_of(pid), "wontfix")
        self.add("wf")
        self.assertEqual(self.state_of(pid), "wontfix")

    def test_verify_rejected_outside_fixed_unverified(self):
        pid = self.add("vr", "확정 거부 검사")
        code, _ = self.run_rf("verify", str(pid))
        self.assertNotEqual(code, 0)
        self.assertEqual(self.state_of(pid), "open")


if __name__ == "__main__":
    unittest.main()
