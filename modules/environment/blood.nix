{
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  bloodBinDir = "${values.paths.blood_home}/bin";
  bnixRepo = values.paths.bnix_repo;

  bloodWrapper = pkgs.writeShellScriptBin "blood" ''
    set -euo pipefail
    BIN="${bloodBinDir}/blood"
    if [ ! -x "$BIN" ]; then
      echo "Error: Blood toolchain binary not found at $BIN" >&2
      exit 1
    fi
    exec "$BIN" "$@"
  '';

  bloodDevWrapper = pkgs.writeShellScriptBin "blood-dev" ''
    set -euo pipefail
    BIN="${bloodBinDir}/blood-dev"
    if [ ! -x "$BIN" ]; then
      echo "Error: Blood dev binary not found at $BIN" >&2
      exit 1
    fi
    exec "$BIN" "$@"
  '';

  bnixDev = pkgs.writeShellScriptBin "bnix-dev" ''
        set -euo pipefail
        REPO_DIR="${bnixRepo}"
        if [ ! -d "$REPO_DIR" ]; then
          echo "Error: bnix workspace not found at $REPO_DIR" >&2
          exit 1
        fi

        export PATH="${bloodBinDir}:${pkgs.lld}/bin:${pkgs.clang}/bin:$PATH"
        cd "$REPO_DIR"

        cmd="''${1:-all}"
        if [ $# -gt 0 ]; then
          shift
        fi

        case "$cmd" in
          check)
            exec blood check "$@"
            ;;
          lint)
            exec blood lint "$@"
            ;;
          test)
            exec blood test "$@"
            ;;
          test-vm)
            exec blood test --engine vm "$@"
            ;;
          test-release)
            exec blood test --engine native --release "$@"
            ;;
          status)
            exec ${pkgs.git}/bin/git status -sb "$@"
            ;;
          all)
            blood check
            blood lint
            blood test "$@"
            ;;
          -h|--help|help)
            cat <<'EOF'
    usage: bnix-dev [check|lint|test|test-vm|test-release|all|status] [args...]

    Runs Blood workspace checks in the configured bnix repository:
      check         Run `blood check`
      lint          Run `blood lint`
      test          Run `blood test` (native dev via ld.lld)
      test-vm       Run `blood test --engine vm`
      test-release  Run `blood test --engine native --release`
      status        Run `git status -sb`
      all           Run check, lint, and test sequentially (default)
    EOF
            ;;
          *)
            echo "Error: unknown bnix-dev subcommand '$cmd'. Run 'bnix-dev --help'." >&2
            exit 2
            ;;
        esac
  '';

  bloodPathSnippet = ''
    if [ -d "${bloodBinDir}" ]; then
      case ":$PATH:" in
        *":${bloodBinDir}:"*) ;;
        *) export PATH="${bloodBinDir}:$PATH" ;;
      esac
    fi
  '';
in {
  # Include lld (ld.lld + wasm-ld): avoids the ld.bfd (binutils) TLS mismatch on
  # __blood_heap_allocs in libblood_std during native dev builds and supports wasm targets.
  environment.systemPackages = [
    pkgs.lld
    bloodWrapper
    bloodDevWrapper
    bnixDev
  ];

  environment.extraInit = bloodPathSnippet;

  programs.zsh = {
    shellInit = bloodPathSnippet;
    shellAliases = {
      bnix-cd = "cd ${bnixRepo}";
    };
  };
}
