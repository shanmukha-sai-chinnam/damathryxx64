{
  config,
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  dotsVal = pkgs.writeShellScriptBin "dots-val" ''
    set -euo pipefail
    VAL_FILE="${values.paths.dots_repo}/values.json"
    [ -f "$VAL_FILE" ] || { echo "Error: values.json not found at $VAL_FILE" >&2; exit 1; }
    [ $# -gt 0 ] || exec ${pkgs.jq}/bin/jq '.' "$VAL_FILE"

    RAW_PATH="''${1#.}"
    PATH_EXISTS=$(${pkgs.jq}/bin/jq --arg path "$RAW_PATH" 'getpath($path | split(".")) != null' "$VAL_FILE")
    [ "$PATH_EXISTS" = "true" ] || { echo "Error: Key '$1' not found in $VAL_FILE" >&2; exit 1; }
    exec ${pkgs.jq}/bin/jq -r ".$RAW_PATH" "$VAL_FILE"
  '';

  dotsValidate = pkgs.writeShellScriptBin "dots-validate" ''
        set -euo pipefail
        cd "${values.paths.dots_repo}"

        echo "==> [1/6] Checking values.json..."
        if [ -f "values.json" ]; then
          ${pkgs.jq}/bin/jq empty values.json
          ${pkgs.python3}/bin/python3 -c '
    import json, sys
    d = json.load(open("values.json"))
    req = ["identity", "system", "wsl", "windows", "paths", "github", "security"]
    missing = [k for k in req if k not in d]
    if missing:
        print(f"Error: values.json missing keys: {missing}", file=sys.stderr)
        sys.exit(1)
    '
        fi

        echo "==> [2/6] Checking Nix format (alejandra)..."
        ${pkgs.alejandra}/bin/alejandra -c .

        echo "==> [3/6] Checking Nix lint (statix)..."
        ${pkgs.statix}/bin/statix check .

        echo "==> [4/6] Checking dead code (deadnix)..."
        ${pkgs.deadnix}/bin/deadnix .

        echo "==> [5/6] Running nix flake check..."
        ${config.nix.package}/bin/nix flake check --impure

        echo "==> [6/6] Running nether-ward SAST..."
        if command -v nether-ward >/dev/null 2>&1; then
          nether-ward threat --sast .
        else
          echo "  -> nether-ward not in PATH; skipping SAST scan."
        fi

        echo "[ok] All validation checks passed."
  '';

  dotsSwitch = pkgs.writeShellScriptBin "dots-switch" ''
    set -euo pipefail
    cd "${values.paths.dots_repo}"
    exec ${pkgs.nh}/bin/nh os switch "$@"
  '';

  dotsTestVm = pkgs.writeShellScriptBin "dots-test-vm" ''
    set -euo pipefail
    cd "${values.paths.dots_repo}"
    echo "==> Dry-building NixOS..."
    TOPLEVEL=$(${config.nix.package}/bin/nix build .#nixosConfigurations.nixos.config.system.build.toplevel --impure --no-link --print-out-paths)
    echo "  -> $TOPLEVEL"
    if [ -d "/run/current-system" ] && [ -x "${pkgs.nvd}/bin/nvd" ]; then
      ${pkgs.nvd}/bin/nvd diff /run/current-system "$TOPLEVEL" || true
    fi
  '';

  dotsMaintain = pkgs.writeShellScriptBin "dots-maintain" ''
    set -euo pipefail
    DO_PULL=false
    DO_UPDATE=false
    DO_SWITCH=false
    DO_CLEAN=false
    SKIP_TESTS=false
    PASS_ARGS=()

    for arg in "$@"; do
      case "$arg" in
        --pull) DO_PULL=true ;;
        --update) DO_UPDATE=true ;;
        --switch) DO_SWITCH=true ;;
        --clean) DO_CLEAN=true ;;
        --all)
          DO_PULL=true
          DO_UPDATE=true
          DO_SWITCH=true
          DO_CLEAN=true
          ;;
        --skip-tests) SKIP_TESTS=true ;;
        -h|--help)
          printf '%s\n' \
            "Usage: dots-maintain [--pull] [--update] [--switch] [--clean] [--all] [--skip-tests]" \
            "  --pull        Fetch and rebase from origin (autostash)" \
            "  --update      Update flake.lock inputs" \
            "  --switch      Apply live NixOS switch, sync skills, and check systemd units" \
            "  --clean       Vacuum journals and run nh clean all --keep 3 --keep-since 3d (Blood untouched)" \
            "  --all         Run --pull --update --switch --clean" \
            "  --skip-tests  Skip Python/hook unit tests (dots-validate still runs)"
          exit 0
          ;;
        *)
          PASS_ARGS+=("$arg")
          ;;
      esac
    done

    cd "${values.paths.dots_repo}"

    if [ "$DO_PULL" = true ]; then
      echo "==> Pulling from origin..."
      branch=$(${pkgs.git}/bin/git branch --show-current || echo "")
      if [ -n "$branch" ]; then
        ${pkgs.git}/bin/git fetch --no-write-fetch-head origin "$branch"
        ${pkgs.git}/bin/git rebase --autostash "origin/$branch"
      fi
    fi

    if [ "$DO_UPDATE" = true ]; then
      echo "==> Updating flake.lock..."
      ${config.nix.package}/bin/nix flake update
      if command -v uv >/dev/null 2>&1; then
        uv tool upgrade --all --quiet 2>/dev/null || true
      fi
    fi

    echo "==> Formatting & running dots-validate..."
    ${pkgs.alejandra}/bin/alejandra -q .
    ${dotsValidate}/bin/dots-validate

    if [ "$SKIP_TESTS" = false ] && command -v python3 >/dev/null 2>&1; then
      echo "==> Running unit & hook tests..."
      python3 -m unittest discover -s pkgs/clamav-scanner/tests -p "test_*.py"
      python3 -m unittest discover -s pkgs/mcp-server-typesafe -p "test_*.py"
      python3 -B .agents/tests/test_hooks.py
    fi

    ${dotsTestVm}/bin/dots-test-vm

    if [ "$DO_SWITCH" = true ]; then
      echo "==> Switching live NixOS..."
      ${dotsSwitch}/bin/dots-switch "''${PASS_ARGS[@]}"
      command -v refresh-skills >/dev/null 2>&1 && refresh-skills
      echo "Failed units: system=$(systemctl --failed --no-legend | wc -l) user=$(systemctl --user --failed --no-legend | wc -l)"
    else
      echo "==> Dry-run complete. Use dots-maintain --switch to apply."
    fi

    if [ "$DO_CLEAN" = true ]; then
      echo "==> Cleaning old generations & journals (Blood untouched)..."
      sudo journalctl --vacuum-time=7d || true
      ${pkgs.nh}/bin/nh clean all --keep 3 --keep-since 3d
    fi

    echo "[ok] dots-maintain done."
  '';
in {
  environment.systemPackages = [
    dotsVal
    dotsValidate
    dotsSwitch
    dotsMaintain
    dotsTestVm
  ];
}
