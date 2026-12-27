"""Offline tests. All system actions are replaced at the process boundary."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ScriptTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        shutil.copytree(ROOT / "Scripts", self.root / "Scripts")
        self.config = self.root / "Americano/Resources/Config.xcconfig"
        self.config.parent.mkdir(parents=True)
        self.config.write_text("VERSION = 2.0\nBUILD_NUMBER = 20200101001\n")
        self.env = dict(PATH=f"{self.bin}:/usr/bin:/bin", HOME=directory.name,
                        TMPDIR=directory.name, DEEPSEEK_API_KEY="fixture")
        for cmd in ("git", "gh", "security", "xcrun", "xcodebuild", "curl", "swiftc",
                    "swift", "osascript", "open", "pkill", "screencapture", "sleep"):
            self.stub(cmd, "exit 91")

    def stub(self, cmd, body):
        path = self.bin / cmd
        path.write_text(f'#!/bin/bash\necho "{cmd} $*" >> "$HOME/actions"\n{body}\n')
        path.chmod(0o755)

    def run_script(self, name, *args, success=True):
        result = subprocess.run(["/bin/bash", "Scripts/" + name, *args], cwd=self.root,
                                env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        return result

    def test_retry_logging_is_not_release_content(self):
        self.stub("git", 'echo "feature"')
        self.stub("sleep", "exit 0")
        self.stub("curl", """
if [[ ! -e first ]]; then touch first; exit 28; fi
echo '{"choices":[{"message":{"content":"<h2>Demo</h2>"}}]}'
""")
        result = self.run_script("changelog.sh")
        self.assertIn("retrying", result.stderr)
        self.assertEqual((self.root / "Releases/Americano.app.html").read_text().strip(), "<h2>Demo</h2>")
        self.assertEqual((self.root / "Releases/CHANGELOG.md").read_text().strip(), "## Demo")

    def test_dirty_tree_stops_before_credentials_or_build(self):
        self.stub("git", 'case "$1" in branch) echo main;; status) echo "M  unrelated";; esac')
        result = self.run_script("release-local.sh", success=False)
        self.assertIn("dirty", result.stderr)
        self.assertNotIn("security", (self.root / "actions").read_text())

    def test_git_failures_stop_publication(self):
        self.stub("gh", "exit 0")
        for failure in ("status", "merge-base"):
            with self.subTest(failure=failure):
                self.stub("git", f"""
case "$1" in
    branch) echo main ;;
    {failure}) exit 1 ;;
    rev-parse) exit 1 ;;
    ls-remote) echo remote-head ;;
esac
""")
                result = self.run_script("release-local.sh", success=False)
                self.assertIn("working tree" if failure == "status" else "origin/main", result.stderr)
                self.assertNotIn("security", (self.root / "actions").read_text())

    def test_resume_publishes_feed_only_after_verifying_zip(self):
        self.stub("git", """
case "$1" in
    branch) echo main ;;
    rev-parse|ls-remote) echo fixture-head ;;
    -C) cp "$2/Casks/americano.rb" "$HOME/cask" ;;
esac
""")
        self.stub("gh", """
case "$1 $2" in
    "release view") echo true ;;
    "repo clone") exit 92 ;; # Stop before tap update.
esac
""")
        self.stub("curl", """
while [[ $# -gt 0 && "$1" != "--output" ]]; do shift; done
printf '%s' "$DOWNLOAD" > "$2"
""")
        folder = self.root / "Releases"
        folder.mkdir()
        names = ["Releases/Americano.app.zip", "Releases/Americano.app.html",
                 "Releases/CHANGELOG.md", "appcast.xml"]
        for name in names:
            (self.root / name).write_bytes(b"fixture")
        (self.root / "appcast.xml").write_text(
            '<rss><channel><item><enclosure url="https://github.com/LZhenHong/'
            'Americano/releases/download/v2.0/Americano.app.zip"/></item></channel></rss>'
        )
        checksums = subprocess.check_output(["shasum", "-a", "256", *names], cwd=self.root)
        (folder / "v2.0.sha256").write_bytes(checksums)
        self.env["DOWNLOAD"] = "truncated"
        self.run_script("release-local.sh", "--resume", success=False)
        actions = (self.root / "actions").read_text()
        self.assertIn("gh release upload", actions)
        self.assertNotIn("git push origin HEAD", actions)
        self.env["DOWNLOAD"] = "fixture"
        self.stub("gh", 'case "$1 $2" in "release view") echo false;; "repo clone") mkdir "$4";; esac')
        self.run_script("release-local.sh", "--resume")
        self.assertIn("depends_on macos: :tahoe", (self.root / "cask").read_text())
        actions = (self.root / "actions").read_text()
        self.assertLess(actions.rindex("curl "), actions.index("git push origin HEAD"))
        self.assertEqual(actions.count("gh release upload"), 1)
        self.assertNotIn("xcodebuild", actions)
        self.assertNotIn("security", actions)

    def test_store_retry_increments_without_editing_tracked_config(self):
        original = self.config.read_bytes()
        first = self.run_script("bump-version.sh", "--reserve-mas").stdout.strip()
        second = self.run_script("bump-version.sh", "--reserve-mas").stdout.strip()
        self.assertEqual(self.config.read_bytes(), original)
        self.assertEqual(int(second), int(first) + 1)

    def test_incomplete_capture_blocks_reusing_old_images(self):
        pending = self.root / "Build/store-capture/en-US.pending"
        pending.parent.mkdir(parents=True)
        pending.touch()
        result = self.run_script("store/compose_all.sh", success=False)
        self.assertIn("Incomplete capture", result.stderr)

    def test_missing_capture_never_produces_partial_output(self):
        existing = self.root / "Store/screenshots/en-US/01_onboarding.png"
        existing.parent.mkdir(parents=True)
        existing.write_bytes(b"previous")
        self.stub("swiftc", "exit 0")
        self.run_script("store/compose_all.sh", success=False)
        self.assertEqual(existing.read_bytes(), b"previous")


if __name__ == "__main__":
    unittest.main()
