#!/usr/bin/env python3
"""Unit checks for scripts/common.sh, the helpers shared by the deploy scripts."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

FAKE = '''#!/usr/bin/env bash
printf '%s|%s\\n' "${AWS_PROFILE:-}" "$*" >> "$FAKE_LOG"
printf '%s\\n' "${FAKE_OUTPUT:-}"
'''


class ScriptHelpers(unittest.TestCase):
    def run_helpers(self, snippet, output=''):
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            for name in ('aws', 'tofu'):
                tool = work / name
                tool.write_text(FAKE)
                tool.chmod(0o755)
            log = work / 'calls.log'
            env = dict(os.environ, PATH=f'{work}{os.pathsep}{os.environ["PATH"]}',
                       FAKE_LOG=str(log), FAKE_OUTPUT=output)
            result = subprocess.run(
                ['bash', '-c', f'set -euo pipefail; source scripts/common.sh; {snippet}'],
                cwd=ROOT, env=env, text=True, capture_output=True, timeout=10)
            calls = log.read_text().splitlines() if log.exists() else []
            return result, calls

    def test_tofu_stack_sets_profile_and_directory(self):
        result, calls = self.run_helpers('tofu_stack prod prod-profile output -raw name')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, ['prod-profile|-chdir=envs/prod output -raw name'])

    def test_consumer_account_id_accepts_twelve_digits(self):
        result, calls = self.run_helpers('consumer_account_id dev', output='123456789012')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, '123456789012\n')
        self.assertEqual(calls, ['|sts get-caller-identity --profile dev --query Account --output text'])

    def test_consumer_account_id_rejects_invalid_id(self):
        result, _ = self.run_helpers('consumer_account_id dev', output='not-an-account')
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stderr, 'Invalid consumer AWS account.\n')
        self.assertEqual(result.stdout, '')

    def test_die_writes_to_stderr_and_exits(self):
        result, _ = self.run_helpers('die "stop here"; echo unreachable')
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stderr, 'stop here\n')
        self.assertEqual(result.stdout, '')


if __name__ == '__main__':
    unittest.main()
