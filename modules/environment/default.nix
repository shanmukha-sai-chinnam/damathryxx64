{
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  cb = pkgs.writeShellScriptBin "cb" ''
    if [ -t 0 ]; then
      powershell.exe -NoProfile -Command Get-Clipboard 2>/dev/null | tr -d '\r'
    else
      clip.exe
    fi
  '';
in {
  imports = [
    ./blood.nix
    ./task-runners.nix
  ];

  programs = {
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

  environment = {
    localBinInPath = true;

    systemPackages = with pkgs; [
      cb
      gh
      unzip
      fd
      ripgrep
      less
      killall
      jq
      curl
      openssl
      python3
      nodejs
      uv
      nixd
    ];
  };
}
