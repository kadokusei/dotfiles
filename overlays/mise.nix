_final: prev:
let
  release = platform: tag: sha256: prev.stdenvNoCC.mkDerivation {
    pname = "mise";
    version = prev.lib.removePrefix "v" tag;
    src = prev.fetchurl {
      url = "https://github.com/jdx/mise/releases/download/${tag}/mise-${tag}-${platform}.tar.gz";
      inherit sha256;
    };

    nativeBuildInputs = [ prev.installShellFiles prev.writableTmpDirAsHomeHook ];
    # Preserve the upstream macOS code signature.
    dontFixup = true;
    installPhase = ''
      install -Dm755 bin/mise "$out/bin/mise"
      mkdir -p "$out/lib/mise"
      touch "$out/lib/mise/.disable-self-update"
      installManPage man/man1/mise.1
      for shell in bash fish zsh; do
        "$out/bin/mise" completion "$shell" > "mise.$shell"
        installShellCompletion --cmd mise "--$shell" "mise.$shell"
      done
    '';
    meta.mainProgram = "mise";
  };
in
{
  mise = {
    aarch64-darwin = release "macos-arm64" "v2026.12.8" "4f6c7f7afdbf5286cf3a7c53b36be38012b9f84094611a24b40fc24e83ab617b";
    x86_64-linux = release "linux-x64-musl" "v2026.12.8" "a1dd94dac6bb6cb9b4bd040b15b9654bd1c8ebc7340e65515684003e39b92c2d";
  }.${prev.stdenv.hostPlatform.system};
}
