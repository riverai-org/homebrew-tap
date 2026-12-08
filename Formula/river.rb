class River < Formula
  desc "Agent-first CLI for the River Console control plane"
  homepage "https://github.com/riverai-org/river-cli"
  version "0.1.1"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.1/river-v0.1.1-aarch64-apple-darwin.tar.gz"
      sha256 "83c0220bf4be255b7f322da775684eb3d580d6a15325d583e41f021fb2196a67"
    end

    on_intel do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.1/river-v0.1.1-x86_64-apple-darwin.tar.gz"
      sha256 "caa652eab02f39233cea2468cfecfc9165efc7b736cc685656bb03ff0ae9bf87"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.1/river-v0.1.1-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "8ff0fab454ea780943cd8e9faffbb3d09df1d4cf4de294a393a3139a9d399be0"
    end

    on_intel do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.1/river-v0.1.1-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "e7c3f411822759d919f4efc0f9e25057f35bc8636871afdcf93952c25b0d2000"
    end
  end

  def install
    bin.install "river"
    generate_completions_from_executable(bin/"river", "completions")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/river --version")
  end
end
