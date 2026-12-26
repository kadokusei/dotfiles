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
    aarch64-darwin = release "macos-arm64" "v2026.12.19" "ada2d1804276f4c4b7cd0cd289b54929f385ae2a2a55ac413ca79037da155bcd";
    x86_64-linux = release "linux-x64-musl" "v2026.12.19" "3b0aef88c3bee29454bb2dc050403955e575633ef217a77d2bd2e00b0accae0b";
  }.${prev.stdenv.hostPlatform.system};
}
