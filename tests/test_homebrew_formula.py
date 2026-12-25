"""Verification tests for Homebrew formula generation and install layout."""

from __future__ import annotations

import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
RENDER_SCRIPT = REPO_ROOT / "scripts" / "render-homebrew-formula.py"
REFERENCE_FORMULA = REPO_ROOT / "packaging" / "homebrew" / "one-monokai-terminal.rb"
PALETTE_PATH = REPO_ROOT / "palette" / "one-monokai.json"


def run_renderer(*args: str) -> subprocess.CompletedProcess[str]:
    """Execute render-homebrew-formula.py with the active Python interpreter."""
    return subprocess.run(
        [sys.executable, str(RENDER_SCRIPT), *args],
        capture_output=True,
        text=True,
        check=False,
    )


def run_ruby_syntax_check(formula_path: Path) -> subprocess.CompletedProcess[str]:
    """Check Ruby syntax for a rendered formula file."""
    return subprocess.run(
        ["ruby", "-c", str(formula_path)],
        capture_output=True,
        text=True,
        check=False,
    )


class HomebrewFormulaTests(unittest.TestCase):
    """Verify formula rendering, input validation, and simulated Homebrew layout."""

    def test_render_with_sha256_and_ruby_syntax(self) -> None:
        digest = "A" * 64
        result = run_renderer("--tag", "v1.2.3", "--sha256", digest)
        self.assertEqual(result.returncode, 0, msg=result.stderr)

        formula = result.stdout
        self.assertIn("class OneMonokaiTerminal < Formula", formula)
        self.assertIn(
            'url "https://github.com/EndlessTrax/one-monokai-terminal/releases/download/v1.2.3/one-monokai-terminal-v1.2.3.tar.gz"',
            formula,
        )
        self.assertIn(f'sha256 "{digest.lower()}"', formula)
        self.assertIn("depends_on :macos", formula)
        self.assertIn("pkgshare.install", formula)
        self.assertIn(
            'zsh_function.install_symlink pkgshare/"zsh/functions/prompt_one-monokai_setup"',
            formula,
        )
        self.assertIn("def caveats", formula)
        self.assertIn("test do", formula)

        with tempfile.TemporaryDirectory() as tmpdir:
            formula_file = Path(tmpdir) / "one-monokai-terminal.rb"
            formula_file.write_text(formula, encoding="utf-8")
            ruby_check = run_ruby_syntax_check(formula_file)
            self.assertEqual(
                ruby_check.returncode,
                0,
                msg=ruby_check.stderr or ruby_check.stdout,
            )

    def test_render_with_tarball_computes_sha256(self) -> None:
        payload = b"simulated-one-monokai-release-tarball"
        expected_sha = hashlib.sha256(payload).hexdigest()

        with tempfile.TemporaryDirectory() as tmpdir:
            tarball = Path(tmpdir) / "one-monokai-terminal-v1.2.3.tar.gz"
            tarball.write_bytes(payload)

            result = run_renderer("--tag", "v1.2.3", "--tarball", str(tarball))
            self.assertEqual(result.returncode, 0, msg=result.stderr)
            self.assertIn(f'sha256 "{expected_sha}"', result.stdout)

    def test_invalid_inputs_rejected(self) -> None:
        valid_sha = "0" * 64
        invalid_invocations = [
            ("--tag", "1.0.0", "--sha256", valid_sha),
            ("--tag", 'v1.0.0"', "--sha256", valid_sha),
            ("--tag", "v1.0.0\n", "--sha256", valid_sha),
            ("--tag", "v1.0.0", "--sha256", "abc"),
            ("--tag", "v1.0.0", "--sha256", "g" * 64),
            ("--tag", "v1.0.0", "--sha256", valid_sha, "--repo", "invalid_repo_slug"),
            ("--tag", "v1.0.0", "--sha256", valid_sha, "--url", 'https://example.com/"bad'),
            ("--tag", "v1.0.0"),
        ]

        for args in invalid_invocations:
            with self.subTest(args=args):
                result = run_renderer(*args)
                self.assertNotEqual(result.returncode, 0)

    def test_render_with_custom_https_url_and_ruby_syntax(self) -> None:
        digest = "a" * 64
        valid_urls = [
            "https://downloads.example.com/releases/v1.2.3/one-monokai-terminal-v1.2.3.tar.gz",
            "https://mirror.example.com:8443/org/@team/one-monokai-terminal-v1.2.3.tar.gz?token=abc%3D&v=1",
        ]

        for custom_url in valid_urls:
            with self.subTest(url=custom_url):
                result = run_renderer(
                    "--tag",
                    "v1.2.3",
                    "--sha256",
                    digest,
                    "--url",
                    custom_url,
                )
                self.assertEqual(result.returncode, 0, msg=result.stderr)
                self.assertIn(f'url "{custom_url}"', result.stdout)

                with tempfile.TemporaryDirectory() as tmpdir:
                    formula_file = Path(tmpdir) / "one-monokai-terminal.rb"
                    formula_file.write_text(result.stdout, encoding="utf-8")
                    ruby_check = run_ruby_syntax_check(formula_file)
                    self.assertEqual(
                        ruby_check.returncode,
                        0,
                        msg=ruby_check.stderr or ruby_check.stdout,
                    )

    def test_invalid_url_inputs_rejected(self) -> None:
        valid_sha = "0" * 64
        invalid_urls = [
            # Non-HTTPS / schemeless
            "http://example.com/pkg.tar.gz",
            "file:///etc/passwd",
            "ftp://example.com/pkg.tar.gz",
            "example.com/pkg.tar.gz",
            "//example.com/pkg.tar.gz",
            "https:example.com/pkg.tar.gz",
            # Empty / missing host / malformed netloc or port
            "",
            "https:///pkg.tar.gz",
            "https://:443/pkg.tar.gz",
            "https://example.com:99999/pkg.tar.gz",
            "https://example.com:abc/pkg.tar.gz",
            "https://[::1/pkg.tar.gz",
            # Embedded credentials
            "https://user:pass@example.com/pkg.tar.gz",
            "https://user@example.com/pkg.tar.gz",
            "https://:pass@example.com/pkg.tar.gz",
            "https://@example.com/pkg.tar.gz",
            # Ruby interpolation & escape metacharacters
            "https://example.com/#{system('id')}.tar.gz",
            "https://example.com/#{1+1}.tar.gz",
            "https://example.com/#$LOAD_PATH.tar.gz",
            "https://example.com/#@ivar.tar.gz",
            "https://example.com/pkg.tar.gz#fragment",
            "https://example.com/{a}.tar.gz",
            "https://example.com/a\\b.tar.gz",
            "https://example.com/pkg.tar.gz\\",
            "https://example.com/`id`.tar.gz",
            'https://example.com/"bad',
            "https://example.com/'bad'",
            # Whitespace, control characters, and non-ASCII
            "https://example.com/my pkg.tar.gz",
            "https://example.com/pkg.tar.gz\t",
            "https://example.com/pkg.tar.gz\n",
            "https://example.com/pkg.tar.gz\r",
            "https://example.com/pkg\x07.tar.gz",
            "https://example.com/pkg\x1b[31m.tar.gz",
            "https://example.com/pkg\x7f.tar.gz",
            "https://example.com/caf\u00e9.tar.gz",
        ]

        for bad_url in invalid_urls:
            with self.subTest(url=bad_url):
                result = run_renderer(
                    "--tag",
                    "v1.0.0",
                    "--sha256",
                    valid_sha,
                    "--url",
                    bad_url,
                )
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Error:", result.stderr)

    def test_validate_url_rejects_nul_byte(self) -> None:
        spec = importlib.util.spec_from_file_location(
            "render_homebrew_formula", RENDER_SCRIPT
        )
        self.assertIsNotNone(spec)
        if spec is None:
            self.fail("Failed to create module spec for render-homebrew-formula.py")
        self.assertIsNotNone(spec.loader)
        if spec.loader is None:
            self.fail("Module spec loader is None for render-homebrew-formula.py")

        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)

        with self.assertRaises(ValueError):
            module.validate_url("https://example.com/a\x00b.tar.gz")

    def test_invalid_repo_inputs_rejected(self) -> None:
        valid_sha = "0" * 64
        invalid_repos = [
            # Path traversal / dot segments
            "../..",
            "./repo",
            "../repo",
            "owner/.",
            "owner/..",
            "./.",
            "./..",
            # Invalid GitHub owners
            "-owner/repo",
            "owner-/repo",
            "own--er/repo",
            ".owner/repo",
            "owner./repo",
            "own.er/repo",
            "own_er/repo",
            f"{'a' * 40}/repo",
            # Malformed / oversized slugs
            "",
            "owner",
            "owner/",
            "/repo",
            "owner/repo/extra",
            "owner/repo\n",
            f"owner/{'a' * 101}",
        ]

        for bad_repo in invalid_repos:
            with self.subTest(repo=bad_repo):
                result = run_renderer(
                    "--tag",
                    "v1.0.0",
                    "--sha256",
                    valid_sha,
                    f"--repo={bad_repo}",
                )
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(result.stdout, "")
                self.assertIn("Error:", result.stderr)

    def test_valid_repo_slugs_accepted(self) -> None:
        valid_sha = "0" * 64
        valid_repos = [
            "EndlessTrax/one-monokai-terminal",
            "a/b",
            "my-org-1/user.github.io",
            "my-org/.github",
            "org/repo..name",
        ]

        for valid_repo in valid_repos:
            with self.subTest(repo=valid_repo):
                result = run_renderer(
                    "--tag",
                    "v1.0.0",
                    "--sha256",
                    valid_sha,
                    "--repo",
                    valid_repo,
                )
                self.assertEqual(result.returncode, 0, msg=result.stderr)
                self.assertIn(
                    f'homepage "https://github.com/{valid_repo}"',
                    result.stdout,
                )

    def test_render_single_pass_placeholder_collision_safety(self) -> None:
        sha_a = "a" * 64
        custom_url = "https://example.com/releases/__SHA256__/pkg.tar.gz"
        res_custom = run_renderer(
            "--tag",
            "v1.2.3",
            "--repo",
            "org/__URL__",
            "--url",
            custom_url,
            "--sha256",
            sha_a,
        )
        self.assertEqual(res_custom.returncode, 0, msg=res_custom.stderr)
        self.assertIn('homepage "https://github.com/org/__URL__"', res_custom.stdout)
        self.assertIn(f'url "{custom_url}"', res_custom.stdout)
        self.assertIn(f'sha256 "{sha_a}"', res_custom.stdout)

        with tempfile.TemporaryDirectory() as tmpdir:
            formula_file = Path(tmpdir) / "one-monokai-terminal.rb"
            formula_file.write_text(res_custom.stdout, encoding="utf-8")
            ruby_check = run_ruby_syntax_check(formula_file)
            self.assertEqual(
                ruby_check.returncode,
                0,
                msg=ruby_check.stderr or ruby_check.stdout,
            )

        sha_b = "b" * 64
        res_default = run_renderer(
            "--tag",
            "v1.2.3",
            "--repo",
            "org/__SHA256__",
            "--sha256",
            sha_b,
        )
        self.assertEqual(res_default.returncode, 0, msg=res_default.stderr)
        self.assertIn(
            'homepage "https://github.com/org/__SHA256__"',
            res_default.stdout,
        )
        self.assertIn(
            'url "https://github.com/org/__SHA256__/releases/download/v1.2.3/one-monokai-terminal-v1.2.3.tar.gz"',
            res_default.stdout,
        )
        self.assertIn(f'sha256 "{sha_b}"', res_default.stdout)

        with tempfile.TemporaryDirectory() as tmpdir:
            formula_file = Path(tmpdir) / "one-monokai-terminal.rb"
            formula_file.write_text(res_default.stdout, encoding="utf-8")
            ruby_check = run_ruby_syntax_check(formula_file)
            self.assertEqual(
                ruby_check.returncode,
                0,
                msg=ruby_check.stderr or ruby_check.stdout,
            )

    def test_checked_in_formula_matches_generator_and_ruby_syntax(self) -> None:
        palette = json.loads(PALETTE_PATH.read_text(encoding="utf-8"))
        version = palette["version"]
        result = run_renderer("--tag", f"v{version}", "--placeholder")
        self.assertEqual(result.returncode, 0, msg=result.stderr)

        checked_in = REFERENCE_FORMULA.read_text(encoding="utf-8")
        self.assertEqual(checked_in, result.stdout)

        ruby_check = run_ruby_syntax_check(REFERENCE_FORMULA)
        self.assertEqual(
            ruby_check.returncode,
            0,
            msg=ruby_check.stderr or ruby_check.stdout,
        )

    def test_simulated_homebrew_install_layout(self) -> None:
        with tempfile.TemporaryDirectory() as tmpdir:
            prefix = Path(tmpdir) / "homebrew"
            cellar_pkg = prefix / "Cellar" / "one-monokai-terminal" / "1.0.0"
            cellar_pkgshare = cellar_pkg / "share" / "one-monokai-terminal"
            cellar_zsh_fn = cellar_pkg / "share" / "zsh" / "site-functions"
            prefix_share = prefix / "share"
            prefix_zsh_fn = prefix_share / "zsh" / "site-functions"

            cellar_pkgshare.mkdir(parents=True)
            cellar_zsh_fn.mkdir(parents=True)
            prefix_zsh_fn.mkdir(parents=True)

            for file_name in ("one-monokai.zsh-theme", "one-monokai.plugin.zsh"):
                shutil.copy2(REPO_ROOT / file_name, cellar_pkgshare / file_name)
            for dir_name in ("palette", "scripts", "terminal", "zsh"):
                shutil.copytree(REPO_ROOT / dir_name, cellar_pkgshare / dir_name)

            # Mirror Homebrew's zsh_function.install_symlink and prefix linking.
            (cellar_zsh_fn / "prompt_one-monokai_setup").symlink_to(
                cellar_pkgshare / "zsh" / "functions" / "prompt_one-monokai_setup"
            )
            (prefix_share / "one-monokai-terminal").symlink_to(cellar_pkgshare)
            (prefix_zsh_fn / "prompt_one-monokai_setup").symlink_to(
                cellar_zsh_fn / "prompt_one-monokai_setup"
            )

            env = {**os.environ, "TERM": "xterm-256color"}

            theme_script = (
                f'source "{prefix_share}/one-monokai-terminal/one-monokai.zsh-theme" && '
                'print -r -- "$PROMPT|$CLICOLOR"'
            )
            theme_res = subprocess.run(
                ["zsh", "-f", "-c", theme_script],
                capture_output=True,
                text=True,
                env=env,
                check=False,
            )
            self.assertEqual(theme_res.returncode, 0, msg=theme_res.stderr)
            self.assertIn("%F{4}", theme_res.stdout)
            self.assertTrue(theme_res.stdout.strip().endswith("|1"))

            extras_script = (
                f'source "{prefix_share}/one-monokai-terminal/zsh/extras/syntax-highlighting.zsh" && '
                'print -r -- "$ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE"'
            )
            extras_res = subprocess.run(
                ["zsh", "-f", "-c", extras_script],
                capture_output=True,
                text=True,
                env=env,
                check=False,
            )
            self.assertEqual(extras_res.returncode, 0, msg=extras_res.stderr)
            self.assertEqual(extras_res.stdout.strip(), "fg=8")

            promptinit_script = (
                f'fpath=("{prefix_zsh_fn}" $fpath); '
                "autoload -Uz promptinit && promptinit; "
                "prompt -l; "
                "prompt one-monokai; "
                'print -r -- "$PROMPT"'
            )
            promptinit_res = subprocess.run(
                ["zsh", "-f", "-c", promptinit_script],
                capture_output=True,
                text=True,
                env=env,
                check=False,
            )
            self.assertEqual(promptinit_res.returncode, 0, msg=promptinit_res.stderr)
            self.assertIn("one-monokai", promptinit_res.stdout)
            self.assertIn("%F{4}", promptinit_res.stdout)

            plutil_res = subprocess.run(
                ["plutil", "-lint", str(prefix_share / "one-monokai-terminal" / "terminal" / "OneMonokai.terminal")],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(plutil_res.returncode, 0, msg=plutil_res.stderr or plutil_res.stdout)


if __name__ == "__main__":
    unittest.main()
