{
  config,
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
          echo "Error: bloody-nix workspace not found at $REPO_DIR" >&2
          exit 1
        fi

        cd "$REPO_DIR"

        cmd="''${1:-all}"
        if [ $# -gt 0 ]; then
          shift
        fi

        case "$cmd" in
          status|-h|--help|help)
            ;;
          *)
            if [ -z "''${IN_NIX_SHELL:-}" ]; then
              exec ${config.nix.package}/bin/nix develop "$REPO_DIR" --command "$0" "$cmd" "$@"
            fi
            ;;
        esac

        export PATH="${bloodBinDir}:$PATH"
    # bloody-nix's flake devShell (clang-23) can miss NixOS crt/glibc search paths under blood;
    # pin BLOOD_CC to clang 21 wrapper unless explicitly overridden.
    export BLOOD_CC="''${BLOOD_CC:-${pkgs.clang_21}/bin/clang}"

        # Never invoke bare `blood test` or `--engine native --dev` on NixOS-WSL
        # (`ld.bfd` 2.46 + `clang` 21 TLS mismatch); use VM or `--engine native --release`.
        case "$cmd" in
          all|check)
            exec ./scripts/check.sh "$@"
            ;;
          fast)
            exec ./scripts/check.sh --fast "$@"
            ;;
          sanitizers)
            exec ./scripts/check.sh --sanitizers "$@"
            ;;
          blood-check)
            exec blood check "$@"
            ;;
          lint)
            exec blood lint "$@"
            ;;
          test)
            BLOOD_TEST_VM=1 blood test --release "$@"
            exec blood test --engine native --release "$@"
            ;;
          test-vm)
            exec env BLOOD_TEST_VM=1 blood test --release "$@"
            ;;
          test-release)
            exec blood test --engine native --release "$@"
            ;;
          bootstrap)
            exec ./scripts/bootstrap_check.sh "$@"
            ;;
          qemu)
            exec ./scripts/test_qemu.sh "$@"
            ;;
          rootfs)
            exec ./scripts/build_rootfs.sh "$@"
            ;;
          upgrade)
            exec ./scripts/upgrade_blood.sh "$@"
            ;;
          status)
            exec ${pkgs.git}/bin/git status -sb "$@"
            ;;
          -h|--help|help)
            cat <<'EOF'
    usage: bnix-dev [subcommand] [args...]

    Runs bloody-nix / BloodyOS workflows inside the repository flake devShell:
      check | all   Run `./scripts/check.sh` (full verification gate, default)
      fast          Run `./scripts/check.sh --fast` (check, lint, VM release tests)
      sanitizers    Run `./scripts/check.sh --sanitizers` (guard, ubsan, asan, fuzz)
      blood-check   Run incremental `blood check`
      lint          Run `blood lint`
      test          Run VM release tests and native release tests
      test-vm       Run `BLOOD_TEST_VM=1 blood test --release`
      test-release  Run `blood test --engine native --release`
      bootstrap     Run `./scripts/bootstrap_check.sh` (6/6 double-bootstrap)
      qemu          Run `./scripts/test_qemu.sh` (QEMU Linux serial boot smoke test)
      rootfs        Run `./scripts/build_rootfs.sh` (WSL2 / QEMU rootfs images)
      upgrade       Run `./scripts/upgrade_blood.sh` (check/apply Blood release)
      status        Run `git status -sb`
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
  # Keep only lld + thin Blood shims globally; bnix-dev delegates workspace tasks
  # to bloody-nix's own flake devShell so base NixOS avoids duplicating its packages.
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
      bloody-cd = "cd ${bnixRepo}";
      bloody-dev = "bnix-dev";
    };
  };
}
