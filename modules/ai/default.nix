{pkgs, ...}: {
  imports = [
    ./skills.nix
    ./mcp.nix
    ./nether-ward.nix
  ];

  environment.systemPackages = [
    pkgs.antigravity-cli
  ];
}
