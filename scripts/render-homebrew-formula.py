#!/usr/bin/env python3
"""Render the Homebrew formula for one-monokai-terminal."""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

DEFAULT_REPO = "EndlessTrax/one-monokai-terminal"
PLACEHOLDER_SHA256 = "REPLACE_WITH_RELEASE_TARBALL_SHA256"

TAG_PATTERN = re.compile(r"^v[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?\Z")
SHA256_PATTERN = re.compile(r"^[0-9a-f]{64}\Z")
# GitHub owner: 1-39 ASCII alphanumerics with single internal hyphens (no dots/underscores).
# GitHub repo: 1-100 [A-Za-z0-9_.-] characters, excluding '.' and '..' path-traversal segments.
REPO_PATTERN = re.compile(
    r"^[A-Za-z0-9](?:[A-Za-z0-9]|-(?=[A-Za-z0-9])){0,38}/(?!\.{1,2}\Z)[A-Za-z0-9_.-]{1,100}\Z"
)
# Strict RFC 3986 URI character allowlist excluding Ruby-unsafe characters
# ('#', "'", '"', '\\', '`', '{', '}'), whitespace, control chars, and non-ASCII.
URL_ALLOWED_PATTERN = re.compile(r"^[A-Za-z0-9._~:/?\[\]@!$&()*+,;=%-]+\Z")
PLACEHOLDER_PATTERN = re.compile(r"__(?:REPO|URL|SHA256)__")

FORMULA_TEMPLATE = r"""class OneMonokaiTerminal < Formula
  desc "Color profile for macOS Terminal.app and native Zsh prompt theme"
  homepage "https://github.com/__REPO__"
  url "__URL__"
  sha256 "__SHA256__"
  license "MIT"

  depends_on :macos

  def install
    pkgshare.install "one-monokai.zsh-theme",
                     "one-monokai.plugin.zsh",
                     "palette",
                     "scripts",
                     "terminal",
                     "zsh"
    zsh_function.install_symlink pkgshare/"zsh/functions/prompt_one-monokai_setup"
  end

  def caveats
    <<~EOS
      1. Import the Terminal.app profile:
           open "#{HOMEBREW_PREFIX}/share/one-monokai-terminal/terminal/OneMonokai.terminal"
         Then in Terminal -> Settings -> Profiles, select "One Monokai" and click "Default".

      2. Enable the Zsh prompt theme by adding to your ~/.zshrc:
           source "#{HOMEBREW_PREFIX}/share/one-monokai-terminal/one-monokai.zsh-theme"

         Or use native Zsh promptinit (without auto-loading LSCOLORS):
           fpath=("#{HOMEBREW_PREFIX}/share/zsh/site-functions" $fpath)
           autoload -Uz promptinit && promptinit
           prompt one-monokai

      Optional zsh-syntax-highlighting & zsh-autosuggestions presets:
        source "#{HOMEBREW_PREFIX}/share/one-monokai-terminal/zsh/extras/syntax-highlighting.zsh"
    EOS
  end

  test do
    assert_path_exists pkgshare/"terminal/OneMonokai.terminal"
    system "plutil", "-lint", pkgshare/"terminal/OneMonokai.terminal"

    ENV["TERM"] = "xterm-256color"
    theme_cmd = "zsh -f -c 'source \"#{pkgshare}/one-monokai.zsh-theme\" && print -r -- $PROMPT'"
    assert_match "%F{4}", shell_output(theme_cmd)

    promptinit_cmd = "zsh -f -c 'fpath=(\"#{zsh_function}\" $fpath); " \
                     "autoload -Uz promptinit && promptinit; prompt -l'"
    assert_match "one-monokai", shell_output(promptinit_cmd)
  end
end
"""


def validate_tag(tag: str) -> str:
    """Validate a semantic release tag starting with 'v'."""
    if not TAG_PATTERN.match(tag):
        raise ValueError(
            f"Invalid --tag {tag!r}; expected format like v1.0.0 or v1.0.0-rc.1"
        )
    return tag


def validate_repo(repo: str) -> str:
    """Validate an owner/repo GitHub repository slug."""
    if not REPO_PATTERN.match(repo):
        raise ValueError(
            f"Invalid --repo {repo!r}; expected a valid GitHub owner/repo slug"
        )
    return repo


def validate_url(url: str) -> str:
    """Validate an explicit formula tarball URL for HTTPS and Ruby string safety."""
    if not url or not URL_ALLOWED_PATTERN.match(url):
        raise ValueError(
            f"Invalid --url {url!r}; URL must use only safe RFC 3986 ASCII characters "
            "without whitespace, control characters, quotes, or Ruby interpolation/escape characters"
        )

    try:
        parsed = urlsplit(url)
        _ = parsed.port
    except ValueError as exc:
        raise ValueError(f"Invalid --url {url!r}; malformed URL: {exc}") from exc

    if parsed.scheme != "https":
        raise ValueError(
            f"Invalid --url {url!r}; URL must use the https:// scheme"
        )

    if (
        parsed.username is not None
        or parsed.password is not None
        or "@" in parsed.netloc
    ):
        raise ValueError(
            f"Invalid --url {url!r}; URL must not contain embedded credentials"
        )

    if not parsed.netloc or not parsed.hostname:
        raise ValueError(
            f"Invalid --url {url!r}; URL must include a non-empty hostname"
        )

    return url


def validate_sha256(sha256: str) -> str:
    """Validate and normalize a 64-character hexadecimal SHA-256 digest."""
    normalized = sha256.lower()
    if not SHA256_PATTERN.match(normalized):
        raise ValueError(
            f"Invalid --sha256 {sha256!r}; expected 64 hexadecimal characters"
        )
    return normalized


def compute_tarball_sha256(tarball_path: Path) -> str:
    """Compute the lowercase SHA-256 hex digest for a tarball file."""
    if not tarball_path.is_file():
        raise ValueError(f"Tarball not found or not a regular file: {tarball_path}")
    digest = hashlib.sha256()
    with tarball_path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest().lower()


def render_formula(*, repo: str, url: str, sha256: str) -> str:
    """Render the Homebrew Ruby formula text from validated inputs in a single pass."""
    replacements = {
        "__REPO__": repo,
        "__URL__": url,
        "__SHA256__": sha256,
    }
    # Single-pass replacement keeps Ruby #{...} interpolation untouched and prevents
    # substituted values containing placeholder tokens from being re-substituted.
    return PLACEHOLDER_PATTERN.sub(
        lambda match: replacements[match.group(0)],
        FORMULA_TEMPLATE,
    )


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    """Parse CLI arguments for formula rendering."""
    parser = argparse.ArgumentParser(
        description="Render the Homebrew formula for one-monokai-terminal."
    )
    parser.add_argument(
        "--tag",
        required=True,
        help="Release tag (e.g. v1.0.0)",
    )

    checksum_group = parser.add_mutually_exclusive_group(required=True)
    checksum_group.add_argument(
        "--sha256",
        help="64-character hex SHA-256 digest of the release tarball",
    )
    checksum_group.add_argument(
        "--tarball",
        type=Path,
        help="Path to the release .tar.gz tarball to hash",
    )
    checksum_group.add_argument(
        "--placeholder",
        action="store_true",
        help="Emit a pre-release placeholder SHA-256",
    )

    parser.add_argument(
        "--repo",
        default=DEFAULT_REPO,
        help=f"GitHub repository slug (default: {DEFAULT_REPO})",
    )
    parser.add_argument(
        "--url",
        default=None,
        help="Override tarball download URL",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=None,
        help="Write rendered formula to this file instead of stdout",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    """CLI entrypoint."""
    args = parse_args(argv)

    try:
        tag = validate_tag(args.tag)
        repo = validate_repo(args.repo)
        url = (
            validate_url(args.url)
            if args.url is not None
            else f"https://github.com/{repo}/releases/download/{tag}/one-monokai-terminal-{tag}.tar.gz"
        )
        if args.placeholder:
            sha256 = PLACEHOLDER_SHA256
        elif args.sha256 is not None:
            sha256 = validate_sha256(args.sha256)
        else:
            sha256 = compute_tarball_sha256(args.tarball)
    except (ValueError, OSError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1

    rendered = render_formula(repo=repo, url=url, sha256=sha256)

    if args.output is not None:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        with args.output.open("w", encoding="utf-8", newline="\n") as handle:
            handle.write(rendered)
    else:
        sys.stdout.write(rendered)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
