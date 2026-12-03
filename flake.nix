{
  description = "Home infrastructure: Tailscale ACLs (OpenTofu) and host hardening (Ansible)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      git-hooks,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      checks = forAllSystems (
        system: pkgs: {
          pre-commit = git-hooks.lib.${system}.run {
            src = ./.;
            hooks = {
              # Formatters
              nixfmt.enable = true;
              terraform-format.enable = true; # `tofu fmt`
              end-of-file-fixer.enable = true;
              trim-trailing-whitespace.enable = true;

              # Linters
              tflint.enable = true;
              yamllint.enable = true;
              ansible-lint.enable = true;

              # Safety
              check-added-large-files.enable = true;
              detect-private-keys.enable = true;
              gitleaks.enable = true;
            };
          };
        }
      );

      formatter = forAllSystems (system: pkgs: pkgs.nixfmt);

      devShells = forAllSystems (
        system: pkgs: {
          default = pkgs.mkShell {
            packages = [
              pkgs.opentofu
              pkgs.ansible
            ]
            ++ self.checks.${system}.pre-commit.enabledPackages;
            # Installs the git hooks on entry. LD_LIBRARY_PATH from the desktop
            # session breaks tools built against this nixpkgs.
            shellHook = ''
              unset LD_LIBRARY_PATH
              ${self.checks.${system}.pre-commit.shellHook}
            '';
          };
        }
      );
    };
}
