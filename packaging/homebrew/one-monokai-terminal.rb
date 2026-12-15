class OneMonokaiTerminal < Formula
  desc "Color profile for macOS Terminal.app and native Zsh prompt theme"
  homepage "https://github.com/EndlessTrax/one-monokai-terminal"
  url "https://github.com/EndlessTrax/one-monokai-terminal/releases/download/v1.0.0/one-monokai-terminal-v1.0.0.tar.gz"
  sha256 "REPLACE_WITH_RELEASE_TARBALL_SHA256"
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
