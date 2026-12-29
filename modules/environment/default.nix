{
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: {
  imports = [
    ./blood.nix
    ./task-runners.nix
  ];

  programs = {
    zsh = {
      enable = true;
      enableCompletion = true;
      enableBashCompletion = true;

      shellAliases = {
        validate = "dots-validate";
        build = "dots-build";
        switch = "dots-switch";
        upgrade = "dots-upgrade";
        maintain = "dots-maintain";
        clean = "dots-clean";
        test-vm = "dots-test-vm";
        dots-sync = "dots-workspace-sync";
        dots-status = "git status -sb";

        doctor = "antigravity-superpowers doctor";
        sync-skills = "refresh-skills";
      };

      setOptions = [
        "AUTO_CD"
        "AUTO_PUSHD"
        "PUSHD_IGNORE_DUPS"
        "PUSHD_SILENT"
        "EXTENDED_HISTORY"
        "HIST_EXPIRE_DUPS_FIRST"
        "HIST_IGNORE_DUPS"
        "HIST_IGNORE_ALL_DUPS"
        "HIST_FIND_NO_DUPS"
        "HIST_IGNORE_SPACE"
        "HIST_SAVE_NO_DUPS"
        "SHARE_HISTORY"
        "INTERACTIVE_COMMENTS"
      ];

      shellInit = ''
        export ZSH_DISABLE_COMPFIX="true"
      '';

      interactiveShellInit = ''
        # WSL clipboard bridge
        cb() {
          if [ -t 0 ]; then
            powershell.exe -NoProfile -Command Get-Clipboard 2>/dev/null | tr -d '\r'
          else
            clip.exe
          fi
        }
      '';
    };

    git = {
      enable = true;
      config = {
        user = {
          name = values.identity.name;
          email = values.identity.email;
        };
      };
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    bash.completion.enable = true;
    command-not-found.enable = false;
  };

  # AI agent & build essentials (NixOS, Antigravity, Blood/bnix)
  environment = {
    localBinInPath = true;

    systemPackages = with pkgs; [
      # Search, JSON, network & process utilities used by agents
      gh
      unzip
      fd
      ripgrep
      less
      killall
      jq
      curl
      pciutils
      openssl
      libnotify

      # Compilers and language runtimes
      (python3.withPackages (ps: [ps.pip]))
      nodejs
      uv
      gcc
      clang
      cmake
      gnumake
      pkg-config
      nixd
    ];

    pathsToLink = [
      "/share/zsh"
      "/share/bash-completion"
    ];
    shells = [pkgs.zsh];
  };

  users.defaultUserShell = pkgs.zsh;
}
