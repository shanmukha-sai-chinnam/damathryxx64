{pkgs, ...}: let
  skillsSyncScript = pkgs.writeShellScript "agent-skills-sync" ''
    set -eu
    export PATH="${pkgs.lib.makeBinPath (with pkgs; [coreutils bash findutils])}:$PATH"

    CONFIG_DIR="$HOME/.gemini/config"
    SKILLS_DIR="$CONFIG_DIR/skills"
    RULES_DIR="$CONFIG_DIR/rules"
    AGENTS_DIR="$CONFIG_DIR/agents"
    WORKFLOWS_DIR="$CONFIG_DIR/workflows"

    mkdir -p "$SKILLS_DIR"

    STAGING_SKILLS=$(mktemp -d)
    cleanup() {
      rm -rf "$STAGING_SKILLS"
    }
    trap cleanup EXIT

    SKILLS_SRC="${../../skills}"
    if [ -d "$SKILLS_SRC/skills" ]; then
      for cat in "$SKILLS_SRC/skills"/*; do
        [ -d "$cat" ] || continue
        for skill in "$cat"/*; do
          if [ -d "$skill" ] && [ -f "$skill/SKILL.md" ]; then
            sname=$(basename "$skill")
            mkdir -p "$STAGING_SKILLS/$sname"
            cp -r --no-preserve=mode "$skill"/* "$STAGING_SKILLS/$sname/"
          fi
        done
      done
    fi

    for existing in "$SKILLS_DIR"/*; do
      if [ -d "$existing" ]; then
        sname=$(basename "$existing")
        [ -d "$STAGING_SKILLS/$sname" ] || rm -rf "$existing"
      fi
    done

    # Remove stale legacy rules, agents, and workflow symlinks from ~/.gemini/config
    for stale_dir in "$RULES_DIR" "$AGENTS_DIR" "$WORKFLOWS_DIR"; do
      if [ -d "$stale_dir" ]; then
        find "$stale_dir" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true
      fi
    done

    cp -r --remove-destination "$STAGING_SKILLS"/* "$SKILLS_DIR/" 2>/dev/null || true
    chmod -R u+w "$CONFIG_DIR" 2>/dev/null || true
  '';

  refreshSkillsScript = pkgs.writeShellScriptBin "refresh-skills" ''
    set -eu
    ${skillsSyncScript}
    echo "[ok] Skills synced to ~/.gemini/config/skills."
  '';
in {
  environment.systemPackages = [refreshSkillsScript];

  systemd.user.services.agent-skills-sync = {
    description = "Sync in-tree skills into ~/.gemini/config";
    wantedBy = ["default.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = skillsSyncScript;
      RemainAfterExit = true;
    };
  };

  system.userActivationScripts.agentSkillsSync = {
    text = "${skillsSyncScript}";
  };
}
