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
    aarch64-darwin = release "macos-arm64" "v2026.12.15" "faabf95980a7394b976e059c09f95d33cc25ea2f7f896950e3d80103bc8520e4";
    x86_64-linux = release "linux-x64-musl" "v2026.12.15" "879d75bb6ce93f4845ca8ff1e0923f8930f38c80b622c5738d4724c7ae946854";
  }.${prev.stdenv.hostPlatform.system};
}
