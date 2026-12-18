{
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  # ── Shared Gemini API Key Resolver ──────────────────────────────────────
  resolveGeminiApiKey = pkgs.writeShellScript "resolve-gemini-api-key" ''
    set -euo pipefail
    ENV_FILE="${values.paths.workspace_root}/nether-ward/.env"
    if [ -f "$ENV_FILE" ]; then
      K="$(${pkgs.gnugrep}/bin/grep -E '^GEMINI_API_KEY=' "$ENV_FILE" | ${pkgs.coreutils}/bin/cut -d '=' -f2- | ${pkgs.coreutils}/bin/tr -d '" ' || true)"
      if [ -n "$K" ]; then
        printf '%s' "$K"
        exit 0
      fi
    fi
    for key_file in "$HOME/.gemini/api_key" "$HOME/.config/gemini/api_key"; do
      if [ -f "$key_file" ]; then
        K="$(${pkgs.coreutils}/bin/tr -d '\r\n ' < "$key_file" 2>/dev/null || true)"
        if [ -n "$K" ]; then
          printf '%s' "$K"
          exit 0
        fi
      fi
    done
  '';

  cleanStaleCcrPid = pkgs.writeShellScript "clean-stale-ccr-pid" ''
    set -eu
    PID_FILE="$HOME/.claude-code-router/.claude-code-router.pid"
    if [ -f "$PID_FILE" ]; then
      PID="$(${pkgs.coreutils}/bin/tr -d '[:space:]' < "$PID_FILE" 2>/dev/null || true)"
      if [ -z "$PID" ] || [ ! -r "/proc/$PID/cmdline" ] || ! ${pkgs.gnugrep}/bin/grep -qa "claude-code-router" "/proc/$PID/cmdline"; then
        ${pkgs.coreutils}/bin/rm -f "$PID_FILE"
      fi
    fi
  '';

  # ── Specify CLI Installer (GitHub Spec-Kit) ───────────────────────────
  # Installs or upgrades specify-cli via uv tool.
  specifyCliInstaller = pkgs.writeShellScript "specify-cli-install" ''
    set -eu
    export PATH="${pkgs.lib.makeBinPath (with pkgs; [uv coreutils bash])}:$PATH"

    if [ ! -x "$HOME/.local/bin/specify" ]; then
      echo "specify-cli: installing via uv tool..."
      ${pkgs.uv}/bin/uv tool install specify-cli || true
    else
      ${pkgs.uv}/bin/uv tool upgrade specify-cli --quiet || true
    fi
  '';

  # ── Antigravity 2.0 Host Launcher ──────────────────────────────────────
  # Launches the Antigravity 2.0 desktop application on the Windows host,
  # attached to this NixOS WSL distribution.
  agy2Launcher = pkgs.writeShellScriptBin "agy2" ''
    set -euo pipefail

    WIN_BIN=""
    if command -v cmd.exe >/dev/null 2>&1; then
      LOCAL_APP_DATA="$(cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')"
      if [ -n "$LOCAL_APP_DATA" ]; then
        CANDIDATE="$(wslpath -u "$LOCAL_APP_DATA/Programs/antigravity/Antigravity.exe" 2>/dev/null || true)"
        if [ -f "$CANDIDATE" ]; then
          WIN_BIN="$CANDIDATE"
        fi
      fi
    fi

    if [ -z "$WIN_BIN" ]; then
      for candidate in /mnt/c/Users/*/AppData/Local/Programs/antigravity/Antigravity.exe; do
        if [ -f "$candidate" ]; then
          WIN_BIN="$candidate"
          break
        fi
      done
    fi

    if [ -z "$WIN_BIN" ] || [ ! -f "$WIN_BIN" ]; then
      echo "Error: Antigravity 2.0 executable not found on Windows host." >&2
      exit 1
    fi

    if [ $# -eq 0 ]; then
      nohup "$WIN_BIN" --wsl-distro=NixOS >/dev/null 2>&1 &
    else
      ARGS=()
      for arg in "$@"; do
        if [[ "$arg" == -* ]]; then
          ARGS+=("$arg")
        elif [[ -e "$arg" ]]; then
          ARGS+=("$(wslpath -w "$arg")")
        else
          ARGS+=("$arg")
        fi
      done
      nohup "$WIN_BIN" --wsl-distro=NixOS "''${ARGS[@]}" >/dev/null 2>&1 &
    fi
  '';

  antigravity2Launcher = pkgs.writeShellScriptBin "antigravity2" ''
    exec ${agy2Launcher}/bin/agy2 "$@"
  '';

  antigravityCliCompat = pkgs.writeShellScriptBin "antigravity-cli" ''
    if [ "$#" -eq 1 ] && [ "$1" = "--version" ]; then
      echo "antigravity-cli $(${pkgs.antigravity-cli}/bin/agy --version)"
      exit 0
    fi
    exec ${pkgs.antigravity-cli}/bin/agy "$@"
  '';

  geminiCliCompat = pkgs.writeShellScriptBin "gemini-cli" ''
    exec ${pkgs.gemini-cli}/bin/gemini "$@"
  '';

  # ── Claude Code Launcher with Gemini Base URL & Dynamic Token ─────────
  claudeLauncher = pkgs.writeShellScriptBin "claude" ''
    set -euo pipefail
    export ANTHROPIC_BASE_URL="''${ANTHROPIC_BASE_URL:-http://127.0.0.1:3456}"
    export ANTHROPIC_AUTH_TOKEN="''${ANTHROPIC_AUTH_TOKEN:-test}"
    export ANTHROPIC_API_KEY="''${ANTHROPIC_API_KEY:-test}"

    if [ -z "''${GEMINI_API_KEY:-}" ]; then
      GEMINI_KEY="$(${resolveGeminiApiKey})"
      if [ -n "$GEMINI_KEY" ]; then
        export GEMINI_API_KEY="$GEMINI_KEY"
      fi
    fi

    exec ${pkgs.claude-code}/bin/claude "$@"
  '';

  claudeCodeCompat = pkgs.writeShellScriptBin "claude-code" ''
    exec ${claudeLauncher}/bin/claude "$@"
  '';

  claudeSettingsInstaller = pkgs.writeShellScript "claude-settings-install" ''
        set -eu
        CLAUDE_DIR="$HOME/.claude"
        CCR_DIR="$HOME/.claude-code-router"
        mkdir -p "$CLAUDE_DIR" "$CCR_DIR"
        SETTINGS_FILE="$CLAUDE_DIR/settings.json"
        CCR_CONFIG="$CCR_DIR/config.json"

        GEMINI_KEY="$(${resolveGeminiApiKey})"

        ENV_JSON='{"ANTHROPIC_BASE_URL":"http://127.0.0.1:3456","ANTHROPIC_AUTH_TOKEN":"test","ANTHROPIC_API_KEY":"test"}'
        if [ -f "$SETTINGS_FILE" ] && ${pkgs.jq}/bin/jq empty "$SETTINGS_FILE" >/dev/null 2>&1; then
          TMP_SETTINGS="$(${pkgs.coreutils}/bin/mktemp)"
          ${pkgs.jq}/bin/jq --argjson env "$ENV_JSON" '.env = ((.env // {}) + $env)' "$SETTINGS_FILE" > "$TMP_SETTINGS"
          ${pkgs.coreutils}/bin/mv "$TMP_SETTINGS" "$SETTINGS_FILE"
        else
          ${pkgs.jq}/bin/jq -n --argjson env "$ENV_JSON" '{env: $env}' > "$SETTINGS_FILE"
        fi
        chmod 600 "$SETTINGS_FILE"

        if [ -n "$GEMINI_KEY" ]; then
          cat <<EOF > "$CCR_CONFIG"
    {
      "LOG": false,
      "HOST": "127.0.0.1",
      "PORT": 3456,
      "API_TIMEOUT_MS": 600000,
      "Providers": [
        {
          "name": "gemini",
          "api_base_url": "https://generativelanguage.googleapis.com/v1beta/models/",
          "api_key": "$GEMINI_KEY",
          "models": [
            "gemini-4-hydrogen",
            "gemini-4-neon",
            "gemini-4-carbon",
            "gemini-4-argon",
            "gemini-flash-latest",
            "gemini-pro-latest"
          ],
          "transformer": {
            "use": ["gemini"]
          }
        }
      ],
      "Router": {
        "default": "gemini,gemini-4-neon",
        "background": "gemini,gemini-4-hydrogen",
        "think": "gemini,gemini-4-carbon",
        "longContext": "gemini,gemini-4-neon",
        "longContextThreshold": 60000
      }
    }
    EOF
          chmod 600 "$CCR_CONFIG"
        fi
  '';
in {
  imports = [
    ./skills.nix
    ./superpowers.nix
    ./mcp.nix
    ./nether-ward.nix
  ];

  nixpkgs.config.problems.handlers.gemini-cli.removal = "ignore";

  environment.sessionVariables = {
    ANTHROPIC_BASE_URL = "http://127.0.0.1:3456";
    ANTHROPIC_AUTH_TOKEN = "test";
    ANTHROPIC_API_KEY = "test";
  };

  # Antigravity, Gemini & Claude Code AI toolkits
  environment.systemPackages = [
    pkgs.antigravity-cli
    pkgs.gemini-cli
    antigravityCliCompat
    geminiCliCompat
    agy2Launcher
    antigravity2Launcher
    pkgs.claude-code-router
    claudeLauncher
    claudeCodeCompat
  ];

  # ── Claude Code Router Background Service ──────────────────────────────
  systemd.user.services.claude-code-router = {
    description = "Claude Code Router Daemon (translates Anthropic Messages API to Gemini)";
    after = ["network.target"];
    wantedBy = ["default.target"];
    unitConfig = {
      ConditionUser = "!root";
    };
    serviceConfig = {
      ExecStartPre = "${cleanStaleCcrPid}";
      ExecStart = "${pkgs.claude-code-router}/bin/ccr start";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  programs.antigravity-superpowers = {
    enable = true;
    installGlobally = false; # Managed declaratively by agent-skills-sync in skills.nix (eliminates boot-time race condition)
  };

  # ── Spec Kit CLI Activation Script ─────────────────────────────────────
  system.userActivationScripts.specifyCli = {
    text = "${specifyCliInstaller}";
  };

  # ── Claude Code Settings Activation Script ─────────────────────────────
  system.userActivationScripts.claudeSettings = {
    text = "${claudeSettingsInstaller}";
  };
}
