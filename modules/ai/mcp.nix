{
  pkgs,
  values ? (import ../../lib/values.nix),
  ...
}: let
  typesafeServerSource =
    builtins.replaceStrings
    ["@WORKSPACE_ROOT@"]
    [values.paths.workspace_root]
    (builtins.readFile ../../pkgs/mcp-server-typesafe/server.py);

  mcpServerTypesafe =
    pkgs.writers.writePython3Bin "mcp-server-typesafe" {
      flakeIgnore = ["E501" "W391" "W293"];
    }
    typesafeServerSource;

  githubMcpServerWrapped = pkgs.writeShellScriptBin "github-mcp-server-wrapped" ''
    export GITHUB_PERSONAL_ACCESS_TOKEN="''${GITHUB_PERSONAL_ACCESS_TOKEN:-$(${pkgs.gh}/bin/gh auth token 2>/dev/null || true)}"
    exec ${pkgs.github-mcp-server}/bin/github-mcp-server stdio "$@"
  '';

  # fastmcp 3.4.7 under mcp_1 has flaky pytest-xdist failures on nixos-unstable;
  # keep mcp-nixos's own test suite active while skipping fastmcp's check phase.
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
    mcp-server-fetch
    mcp-server-filesystem
    mcp-server-git
    mcp-server-sequential-thinking
    mcpServerTypesafe
  ];
}
