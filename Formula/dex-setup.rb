class DexSetup < Formula
  desc "Sign in to DexCode and install Dex"
  homepage "https://dexcode.ai/install"
  url "https://raw.githubusercontent.com/m12n-org/homebrew-tap/2dccdc35fa7af641ef1436c2ddb6602b04decbe8/bootstrap/install.sh"
  version "1.0.1"
  sha256 "363ab783e1a3b82a7204488e31df9927584d25b1b2d518148231a95426c92010"
  license :cannot_represent

  livecheck do
    url "https://dexcode.ai/install.sh"
    regex(/^BOOTSTRAP_VERSION=(\d+(?:\.\d+)+)$/i)
  end

  depends_on "node"
  depends_on "python@3.15"

  uses_from_macos "curl"
  uses_from_macos "zsh"

  on_linux do
    depends_on "git"
  end

  def install
    libexec.install "install.sh"
    # Your own tools come first, because Dex runs with them afterwards. Homebrew's fill in what is missing.
    (bin/"dex-setup").write <<~SH
      #!/bin/bash
      PATH="${PATH}:#{formula_opt_bin("node")}:#{formula_opt_libexec("python@3.15")}/bin:#{HOMEBREW_PREFIX}/bin"
      export PATH
      exec /bin/sh "#{opt_libexec}/install.sh" "$@"
    SH
  end

  def caveats
    <<~EOS
      To sign in to DexCode and install Dex:
        dex-setup

      Already have Dex? Homebrew updates the setup command only. To update Dex:
        dx update
    EOS
  end

  test do
    output = shell_output("#{bin}/dex-setup --version")
    assert_match "dx bootstrap #{version}", output
    assert_match "SHA-256: #{stable.checksum.hexdigest}", output
    assert_match "--device", shell_output("#{bin}/dex-setup --help")
    # A service that isn't there: it stops with a message and installs nothing.
    ENV["DEXCODE_URL"] = "http://127.0.0.1:#{free_port}"
    shell_output("#{bin}/dex-setup --device --yes 2>&1", 1)
    refute_path_exists testpath/".local/share/dex"
  end
end
