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
    aarch64-darwin = release "macos-arm64" "v2026.12.14" "57ee48b83441b48cecab84b88037f114621befa97ec0b67eba05d10a63155548";
    x86_64-linux = release "linux-x64-musl" "v2026.12.14" "aa3cf13ad70b17d66a224be64f00c8c655163d6c737bdffab97e52468fae2f6c";
  }.${prev.stdenv.hostPlatform.system};
}
