_: {
  perSystem =
    {
      lib,
      pkgs,
      ...
    }:
    let
      elixir = pkgs.beam.packages.erlang_28.elixir_1_19;
      beamPackages = pkgs.beam.packagesWith pkgs.beam.interpreters.erlang_28;

      src = pkgs.nix-gitignore.gitignoreSource [
        "/flake.nix"
        "/flake.lock"
        "/shell.nix"
        "/nix/"
        "/result"
        "/*.md"
        "/.git/"
        "/info/"
      ] ../..;

      version = builtins.readFile "${src}/VERSION";
      mixExs = builtins.readFile "${src}/mix.exs";
      appName = builtins.head (builtins.match ".*app:[[:space:]]*:([a-zA-Z0-9_]+).*" mixExs);
      pname = lib.strings.stringAsChars (x: if x == "_" then "-" else x) appName;

      mixNixDeps = pkgs.callPackages "${src}/deps.nix" {
        inherit lib beamPackages;
      };

      # # https://github.com/elixir-cldr/cldr/releases
      # cldr = pkgs.fetchFromGitHub {
      #   owner = "elixir-cldr";
      #   repo = "cldr";
      #   rev = "v2.47.0"; # UPGRADE_THIS / UPDATE_THIS
      #   sha256 = "sha256-p5NpKzAN3YhOVMSTyZVewCd5Sb6XCdbPZClu4B2dQ4M=";
      #   # sha256 = pkgs.lib.fakeHash;
      # };
      phoenix_hidraw_error =
        beamPackages.mixRelease {
          inherit
            pname
            version
            elixir
            src
            mixNixDeps
            ;

          DATABASE_URL = "";
          DATABASE_USER = "";
          DATABASE_PASS = "";
          DATABASE_HOST = "";
          DATABASE_NAME = "";
          SECRET_KEY_BASE = "";

          nativeBuildInputs = [
            pkgs.pkg-config
            pkgs.gcc
            pkgs.gnumake
            pkgs.makeWrapper
          ];
          buildInputs = [
            pkgs.pkg-config
            pkgs.gcc
            pkgs.gnumake
          ];

          postBuild = ''
            tailwind_path="$(mix do \
              app.config --no-deps-check --no-compile, \
              eval 'Tailwind.bin_path() |> IO.puts()')"
            esbuild_path="$(mix do \
              app.config --no-deps-check --no-compile, \
              eval 'Esbuild.bin_path() |> IO.puts()')"

            ln -sfv ${pkgs.tailwindcss_4}/bin/tailwindcss "$tailwind_path"
            ln -sfv ${pkgs.esbuild}/bin/esbuild "$esbuild_path"
            ln -sfv ${mixNixDeps.heroicons} deps/heroicons

            mix do \
              app.config --no-deps-check --no-compile, \
              assets.deploy --no-deps-check
          '';

          meta = {
            mainProgram = "phoenix_hidraw_error";
          };
        };
    in
    {
      options = {
        phoenix_hidraw_error.cldr = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
        };
        phoenix_hidraw_error.elixir = lib.mkOption {
          type = lib.types.package;
          readOnly = true;
        };
      };

      config = {
        # phoenix_hidraw_error = { inherit cldr elixir; };
        phoenix_hidraw_error = { inherit elixir; };

        packages = {
          default = phoenix_hidraw_error;
        };
      };
    };
}
