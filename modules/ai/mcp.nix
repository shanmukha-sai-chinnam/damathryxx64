{pkgs, ...}: let
  githubMcpServerWrapped = pkgs.writeShellScriptBin "github-mcp-server-wrapped" ''
    export GITHUB_PERSONAL_ACCESS_TOKEN="''${GITHUB_PERSONAL_ACCESS_TOKEN:-$(${pkgs.gh}/bin/gh auth token 2>/dev/null || true)}"
    exec ${pkgs.github-mcp-server}/bin/github-mcp-server stdio "$@"
  '';

  # fastmcp pytest-xdist fails intermittently under nixos-unstable sandbox.
  mcpNixosFixed = pkgs.mcp-nixos.override {
    python3Packages = pkgs.python3Packages.overrideScope (_: pyPrev: {
      fastmcp = pyPrev.fastmcp.overridePythonAttrs (_: {
        doCheck = false;
      });
    });
  };
in {
  environment.systemPackages = with pkgs; [
    github-mcp-server
    githubMcpServerWrapped
    mcpNixosFixed
    mcp-server-filesystem
    mcp-server-git
  ];
}
