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
    aarch64-darwin = release "macos-arm64" "v2027.1.1" "cf61f5b6c01fe2616919759cfdecb4e730837a5b83f49ce2fe974ac16ea72de6";
    x86_64-linux = release "linux-x64-musl" "v2027.1.1" "8c3cf5b2b0136b54d6f4d2eb0c560a4d7b54adb93fbeb1619529a06ffc9a166f";
  }.${prev.stdenv.hostPlatform.system};
}
