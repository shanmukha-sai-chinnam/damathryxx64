{
  config,
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  dotsVal = pkgs.writeShellScriptBin "dots-val" ''
    set -euo pipefail
    VAL_FILE="${values.paths.dots_repo}/values.json"
    if [ ! -f "$VAL_FILE" ]; then
      echo "Error: values.json not found at $VAL_FILE" >&2
      exit 1
    fi
    if [ $# -eq 0 ]; then
      exec ${pkgs.jq}/bin/jq '.' "$VAL_FILE"
    fi

    QUERY="$1"
    RAW_PATH="''${QUERY#.}"

    PATH_EXISTS=$(${pkgs.jq}/bin/jq --arg path "$RAW_PATH" '
      getpath($path | split(".")) != null
    ' "$VAL_FILE")

    if [ "$PATH_EXISTS" != "true" ]; then
      echo "Error: Key '$1' not found in $VAL_FILE" >&2
      exit 1
    fi

    exec ${pkgs.jq}/bin/jq -r ".$RAW_PATH" "$VAL_FILE"
  '';

  dotsValidate = pkgs.writeShellScriptBin "dots-validate" ''
        set -euo pipefail
        REPO_DIR="${values.paths.dots_repo}"
        cd "$REPO_DIR"

        echo -e "\033[1;34m==>\033[0m \033[1m[1/6] Validating values.json schema & JSON syntax...\033[0m"
        if [ -f "values.json" ]; then
          ${pkgs.jq}/bin/jq empty values.json
          ${pkgs.python3}/bin/python3 -c '
    import json, sys
    with open("values.json") as f:
        d = json.load(f)
    req = ["identity", "system", "wsl", "windows", "paths", "github", "security"]
    missing = [k for k in req if k not in d]
    if missing:
        print(f"Error: values.json missing required keys: {missing}", file=sys.stderr)
        sys.exit(1)
    '
        fi

        echo -e "\033[1;34m==>\033[0m \033[1m[2/6] Checking Nix code formatting (Alejandra)...\033[0m"
        ${pkgs.alejandra}/bin/alejandra -c .

        echo -e "\033[1;34m==>\033[0m \033[1m[3/6] Checking Nix anti-patterns (Statix)...\033[0m"
        ${pkgs.statix}/bin/statix check .

        echo -e "\033[1;34m==>\033[0m \033[1m[4/6] Checking dead code (Deadnix)...\033[0m"
        ${pkgs.deadnix}/bin/deadnix .

        echo -e "\033[1;34m==>\033[0m \033[1m[5/6] Verifying Nix flake evaluations & checks...\033[0m"
        ${config.nix.package}/bin/nix flake check --impure

        echo -e "\033[1;34m==>\033[0m \033[1m[6/6] Scanning SAST security & secret leakage (Nether Ward)...\033[0m"
        if command -v nether-ward >/dev/null 2>&1; then
          nether-ward threat --sast .
        else
          echo -e "  ↳ nether-ward not found in PATH; skipping SAST scan."
        fi

        echo -e "\033[1;32m[ok] All Nix dots quality gates passed.\033[0m"
  '';

  dotsFmt = pkgs.writeShellScriptBin "dots-fmt" ''
    set -euo pipefail
    REPO_DIR="${values.paths.dots_repo}"
    TARGET="''${1:-$REPO_DIR}"
    exec ${pkgs.alejandra}/bin/alejandra "$TARGET"
  '';

  dotsLint = pkgs.writeShellScriptBin "dots-lint" ''
    set -euo pipefail
    REPO_DIR="${values.paths.dots_repo}"
    cd "$REPO_DIR"
    echo -e "\033[1;34m==> Checking Statix...\033[0m"
    ${pkgs.statix}/bin/statix check .
    echo -e "\033[1;34m==> Checking Deadnix...\033[0m"
    ${pkgs.deadnix}/bin/deadnix .
    echo -e "\033[1;32m[ok] Lint clean (0 warnings).\033[0m"
  '';

  dotsBuild = pkgs.writeShellScriptBin "dots-build" ''
    set -euo pipefail
    exec ${pkgs.nh}/bin/nh os build "$@"
  '';

  dotsSwitch = pkgs.writeShellScriptBin "dots-switch" ''
    set -euo pipefail
    REPO_DIR="${values.paths.dots_repo}"
    cd "$REPO_DIR"
    exec ${pkgs.nh}/bin/nh os switch "$@"
  '';

  dotsMaintain = pkgs.writeShellScriptBin "dots-maintain" ''
        set -euo pipefail
        REPO_DIR="${values.paths.dots_repo}"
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
              cat <<'EOF'
    Usage: dots-maintain [--pull] [--update] [--switch] [--clean] [--all] [--skip-tests]

    Stages (safe dry-run by default unless --switch / --clean / --all is passed):
      --pull        Fetch and rebase repository from origin (autostash enabled)
      --update      Run nix flake update (and uv tool upgrade for non-Blood CLI tools)
      [always]      Format Nix, run 6-stage dots-validate, repo unit tests, and dots-test-vm (nvd diff)
      --switch      Apply live NixOS configuration (nh os switch), sync skills/agents, check systemd health
      --clean       Run non-Blood store/journal cleanup (nh clean all --keep 3 --keep-since 3d)
      --all         Run --pull --update --switch --clean
      --skip-tests  Skip JS/Python/hook unit tests (dots-validate still runs)
    EOF
              exit 0
              ;;
            *)
              PASS_ARGS+=("$arg")
              ;;
          esac
        done

        cd "$REPO_DIR"
        STEP=1

        if [ "$DO_PULL" = true ]; then
          echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Pulling latest changes from origin...\033[0m"
          branch=$(${pkgs.git}/bin/git branch --show-current || echo "")
          if [ -n "$branch" ]; then
            ${pkgs.git}/bin/git fetch --no-write-fetch-head origin "$branch"
            ${pkgs.git}/bin/git rebase --autostash "origin/$branch"
          fi
          STEP=$((STEP + 1))
        fi

        if [ "$DO_UPDATE" = true ]; then
          echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Updating flake.lock inputs...\033[0m"
          ${config.nix.package}/bin/nix flake update
          if command -v uv >/dev/null 2>&1; then
            uv tool upgrade --all --quiet 2>/dev/null || true
          fi
          STEP=$((STEP + 1))
        fi

        echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Formatting Nix & running 6-stage dots-validate...\033[0m"
        ${dotsFmt}/bin/dots-fmt .
        ${dotsValidate}/bin/dots-validate
        STEP=$((STEP + 1))

        if [ "$SKIP_TESTS" = false ]; then
          echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Running monorepo test suites...\033[0m"
          if command -v node >/dev/null 2>&1 && [ -d "pkgs/antigravity-superpowers" ]; then
            (cd pkgs/antigravity-superpowers && node --test tests/*.mjs && node scripts/check-pack.mjs)
            node pkgs/antigravity-superpowers/bin/antigravity-superpowers.js check .
          fi
          if command -v python3 >/dev/null 2>&1; then
            python3 -m unittest discover -s pkgs/clamav-scanner/tests -p "test_*.py"
            python3 -m unittest discover -s pkgs/mcp-server-typesafe -p "test_*.py"
            python3 -B .agents/tests/test_hooks.py
          fi
          STEP=$((STEP + 1))
        fi

        echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Running ephemeral dry-build & closure diff (dots-test-vm)...\033[0m"
        ${dotsTestVm}/bin/dots-test-vm
        STEP=$((STEP + 1))

        if [ "$DO_SWITCH" = true ]; then
          echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Activating live NixOS configuration...\033[0m"
          ${dotsSwitch}/bin/dots-switch "''${PASS_ARGS[@]}"
          if command -v refresh-skills >/dev/null 2>&1; then
            refresh-skills
          fi
          echo -e "  ↳ Failed system units: $(systemctl --failed --no-legend | wc -l) | user units: $(systemctl --user --failed --no-legend | wc -l)"
          STEP=$((STEP + 1))
        else
          echo -e "\033[1;33m==>\033[0m Dry-run complete. Re-run with \033[1mdots-maintain --switch\033[0m to activate live system."
        fi

        if [ "$DO_CLEAN" = true ]; then
          echo -e "\033[1;34m==>\033[0m \033[1m[''$STEP] Cleaning old Nix generations & journals (Blood untouched)...\033[0m"
          sudo journalctl --vacuum-time=7d || true
          ${pkgs.nh}/bin/nh clean all --keep 3 --keep-since 3d
        fi

        echo -e "\033[1;32m[ok] dots-maintain completed successfully.\033[0m"
  '';

  dotsUpgrade = pkgs.writeShellScriptBin "dots-upgrade" ''
    set -euo pipefail
    exec ${dotsMaintain}/bin/dots-maintain --update --switch "$@"
  '';

  dotsClean = pkgs.writeShellScriptBin "dots-clean" ''
    set -euo pipefail
    exec ${pkgs.nh}/bin/nh clean all "$@"
  '';

  dotsWorkspaceSync = pkgs.writeShellScriptBin "dots-workspace-sync" ''
    set -euo pipefail
    WORKSPACE_ROOT="${values.paths.workspace_root}"
    DOTS_REPO="$WORKSPACE_ROOT/${values.paths.dots_name}"
    echo -e "\033[1;36m==> [dots-workspace-sync] Syncing repositories and system...\033[0m"

    REPOS=("${values.paths.dots_name}")

    echo -e "\033[1m==> [1/3] Pulling latest changes from origin across repositories...\033[0m"
    for repo in "''${REPOS[@]}"; do
      repo_path="$WORKSPACE_ROOT/$repo"
      if [ -d "$repo_path/.git" ]; then
        echo -e "  ↳ Pulling \033[36m$repo\033[0m..."
        (
          cd "$repo_path"
          branch=$( ${pkgs.git}/bin/git branch --show-current || echo "" )
          if [ -n "$branch" ]; then
            if ${pkgs.git}/bin/git fetch --no-write-fetch-head origin "$branch" && \
               ${pkgs.git}/bin/git rebase --autostash "origin/$branch"; then
              :
            else
              ${pkgs.git}/bin/git rebase --abort 2>/dev/null || true
              echo -e "    \033[33m[warn] Could not cleanly pull $repo from origin. Continuing...\033[0m"
            fi
          fi
        )
      fi
    done

    echo -e "\n\033[1m==> [2/3] Validating dots flake & quality gates...\033[0m"
    cd "$DOTS_REPO"
    ${dotsValidate}/bin/dots-validate

    echo -e "\n\033[1m==> [3/3] Building and switching NixOS configuration...\033[0m"
    ${pkgs.nh}/bin/nh os switch

    echo -e "\n\033[1;32m[ok] All flakes pulled and NixOS switched successfully.\033[0m"

    if [ -x "${pkgs.libnotify}/bin/notify-send" ]; then
      ${pkgs.libnotify}/bin/notify-send -u normal -a "Antigravity Workspace" "Workspace Flakes Synced" "All repositories pulled and NixOS configuration applied." 2>/dev/null || true
    fi
  '';

  dotsTestVm = pkgs.writeShellScriptBin "dots-test-vm" ''
    set -euo pipefail
    REPO_DIR="${values.paths.dots_repo}"
    cd "$REPO_DIR"
    echo -e "\033[1;36m==> [dots-test-vm] Ephemeral sandbox validation...\033[0m"

    echo -e "\033[1m==> [1/3] Building ephemeral system derivation (dry build)...\033[0m"
    TOPLEVEL=$(${config.nix.package}/bin/nix build .#nixosConfigurations.nixos.config.system.build.toplevel --impure --no-link --print-out-paths)
    echo -e "  ↳ Derivation: \033[32m$TOPLEVEL\033[0m"

    echo -e "\n\033[1m==> [2/3] Comparing changes against live system (nvd diff)...\033[0m"
    if [ -d "/run/current-system" ] && [ -x "${pkgs.nvd}/bin/nvd" ]; then
      ${pkgs.nvd}/bin/nvd diff /run/current-system "$TOPLEVEL" || true
    fi

    echo -e "\n\033[1m==> [3/3] Inspecting systemd unit activation & configuration...\033[0m"
    if [ "$(id -u)" -eq 0 ]; then
      "$TOPLEVEL/bin/switch-to-configuration" dry-activate
    else
      echo -e "  ↳ Non-root user: skipping live dry-activate execution."
      echo -e "  ↳ To test systemd service transitions safely: \033[1;33msudo $TOPLEVEL/bin/switch-to-configuration dry-activate\033[0m"
    fi

    echo -e "\n\033[1;32m[ok] Ephemeral system test completed cleanly (zero mutations).\033[0m"
  '';

  helpNix = pkgs.writeShellScriptBin "help-nix" ''
    echo "NixOS Commands:"
    echo "  dots-maintain [--pull] [--update] [--switch] [--clean] [--all]"
    echo "  dots-validate   - Check values.json, format, lint, flake, and SAST"
    echo "  dots-test-vm    - Dry-build NixOS and show nvd package diff"
    echo "  dots-fmt        - Format Nix files with Alejandra"
    echo "  dots-lint       - Run Statix and Deadnix"
    echo "  dots-build      - Build NixOS without switching"
    echo "  dots-switch     - Switch live NixOS configuration"
    echo "  dots-upgrade    - Alias for dots-maintain --update --switch"
    echo "  dots-clean      - Prune old NixOS generations and store paths"
    echo "  dots-val <key>  - Read a value from values.json"
    echo ""
    echo "Antigravity & Skills:"
    echo "  agy / agy2      - Antigravity CLI (WSL) / Antigravity app (Windows)"
    echo "  refresh-skills  - Sync skills and agents into ~/.gemini/config"
    echo "  cb              - Windows/WSL clipboard helper"
    echo ""
    echo "Blood / bnix:"
    echo "  blood / blood-dev / bnix-dev / bnix-cd"
  '';
in {
  environment.systemPackages = [
    dotsVal
    dotsValidate
    dotsFmt
    dotsLint
    dotsBuild
    dotsSwitch
    dotsMaintain
    dotsUpgrade
    dotsClean
    dotsWorkspaceSync
    dotsTestVm
    helpNix
  ];
}
