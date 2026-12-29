{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.antigravity-superpowers;
  monorepoPkgs = import ../../pkgs {inherit pkgs;};
in {
  options.programs.antigravity-superpowers = {
    enable = lib.mkEnableOption "Antigravity Superpowers CLI";

    package = lib.mkOption {
      type = lib.types.package;
      default = monorepoPkgs.antigravity-superpowers;
      description = "The antigravity-superpowers package to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [cfg.package];
  };
}
