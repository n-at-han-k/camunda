{
  description = "Node.js 24 dev shell for @camunda8/cli (c8ctl)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # `nix run` -> c8ctl cluster start (defaults to 8.10.0-alpha2, override with args).
      # @camunda8/cli isn't in nixpkgs, so fetch it on demand via npx.
      apps = forAllSystems (pkgs:
        let
          c8ctl-start = pkgs.writeShellApplication {
            name = "c8ctl-cluster-start";
            runtimeInputs = [ pkgs.nodejs_24 ];
            text = ''
              version="''${1:-8.10.0-alpha2}"
              shift || true
              exec npx --yes -p @camunda8/cli c8ctl cluster start "$version" "$@"
            '';
          };
        in
        {
          default = {
            type = "app";
            program = "${c8ctl-start}/bin/c8ctl-cluster-start";
          };
        });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.nodejs_24 ];

          # Keep npm's global prefix inside the project so `npm i -g @camunda8/cli`
          # works without root and c8ctl lands on PATH.
          shellHook = ''
            export NPM_CONFIG_PREFIX="$PWD/.npm-global"
            export PATH="$NPM_CONFIG_PREFIX/bin:$PATH"
            echo "node $(node --version) / npm $(npm --version)"
            echo "install: npm install -g @camunda8/cli"
            echo "run:     c8ctl cluster start 8.10.0-alpha2"
          '';
        };
      });
    };
}
