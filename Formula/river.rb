class River < Formula
  desc "Agent-first CLI for the River Console control plane"
  homepage "https://github.com/riverai-org/river-cli"
  version "0.1.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.0/river-v0.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "4c704ca6ea44e4ea5d374038b9e49b50f5c25c06dfd338c959546a1d0a2fb581"
    end

    on_intel do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.0/river-v0.1.0-x86_64-apple-darwin.tar.gz"
      sha256 "aebc7d9edde965a6f6e3d4f91ea192802bb6af8f6fa39b3b4d7b93198a81ed33"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.0/river-v0.1.0-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "6a9cd08f222d26a4917a229cf779021c807378d25007e62c9ed160958fb5fb5d"
    end

    on_intel do
      url "https://github.com/riverai-org/river-cli/releases/download/v0.1.0/river-v0.1.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "e46f75cef4905302b184f57a263dc9a4e71fe62d24ad60999dddbe680296c341"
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
