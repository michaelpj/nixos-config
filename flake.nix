{
  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
      #url = "github:NixOS/nixpkgs?rev=0ce9de036c913724992384bdc4f3509f9409d959";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
    };
    nixinate = {
      url = "github:matthewcroughan/nixinate";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents-nix = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    blog = {
      url = "github:michaelpj/termsandtruthconditions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cv = {
      url = "github:michaelpj/cv";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixos-hardware, home-manager, nixinate, llm-agents-nix, disko, blog, cv }: {


    packages."x86_64-linux" = {
      blog = blog.packages.x86_64-linux.default;
      cv = cv.packages.x86_64-linux.default;
    };

    apps = nixinate.nixinate.x86_64-linux self;
    formatter."x86_64-linux" =
      let pkgs = import nixpkgs { system = "x86_64-linux"; };
      in pkgs.nixpkgs-fmt;

    nixosConfigurations =
      let
        revModule =
          {
            # Let 'nixos-version --json' know about the Git revision
            # of this flake.
            system.configurationRevision = nixpkgs.lib.mkIf (self ? rev) self.rev;
          };
        localNixpkgsModule =
          {
            # For compatibility with other things, puts nixpkgs into NIX_PATH
            environment.etc.nixpkgs.source = nixpkgs;
            nix.nixPath = [ "nixpkgs=/etc/nixpkgs" ];
          };
      in
      {
        clipper = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ./machines/clipper/configuration.nix
            ./profiles/laptop.nix
            ./modules/work/circuithub.nix
            revModule
            localNixpkgsModule
          ];
          specialArgs = { inherit nixos-hardware home-manager llm-agents-nix; };
        };
        schooner = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ./machines/schooner/configuration.nix
            ./profiles/laptop.nix
            ./modules/work/circuithub.nix
            revModule
            localNixpkgsModule
          ];
          specialArgs = { inherit nixos-hardware home-manager llm-agents-nix disko; };
        };
        vps = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ./machines/vultr/configuration.nix
            (import ./profiles/vps.nix { })
            {
              _module.args.nixinate = {
                host = "michaelpj.com";
                sshUser = "michael";
              };
            }
          ];
          specialArgs = {
            blog = blog.packages.x86_64-linux.default;
            cv = cv.packages.x86_64-linux.default;
          };
        };
      };
  };
}
