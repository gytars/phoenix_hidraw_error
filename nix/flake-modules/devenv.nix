{ inputs, ... }:
{
  imports = [ inputs.devenv.flakeModule ];

  perSystem =
    {
      pkgs,
      lib,
      ...
    }:
    let
      my-env = "dev";

      elixir = pkgs.beam.packages.erlang_28.elixir_1_19;

      appName = "phoenix_hidraw_error";

      releaseName = env: "${appName}_${env}";

      inherit (pkgs) nodejs;

      postgres_port = 7000;
      process_compose_port = 7002;

      psql = pkgs.writeShellScriptBin "psql_phoenix_devenv" ''
        exec "${pkgs.postgresql}/bin/psql" --host "$DATABASE_HOST" --user "$DATABASE_USER" --port "$DATABASE_PORT" "$DATABASE_NAME" "$@"
      '';

      devenv = {
        containers = lib.mkForce { }; # https://github.com/cachix/devenv/issues/760
        devenv.root =
          let
            devenvRootFileContent = builtins.readFile inputs.devenv-root.outPath;
          in
          pkgs.lib.mkIf (devenvRootFileContent != "") devenvRootFileContent;
        packages =
          with pkgs;
          [
            elixir
            elixir-ls
            node2nix
            nodejs
            prefetch-npm-deps
            jq
            psql
            esbuild
            tailwindcss_4
            watchman
            poedit
            gcc
            gnumake
          ]
          ++ lib.optionals stdenv.isLinux [
            libnotify # For ExUnit Notifier
            inotify-tools # For file_system
            glibcLocales
          ]
          ++ lib.optional stdenv.isDarwin terminal-notifier;
        enterShell = ''
          export PORT="4000"
          export ENCRYPTION_KEY="your_secure_encryption_key_here"
          export DATABASE_USER="${(releaseName my-env)}_user"
          export DATABASE_PASS="your_secure_password_here"
          export DATABASE_HOST="localhost"
          export DATABASE_PORT="${toString postgres_port}"
          export DATABASE_NAME="${(releaseName my-env)}"
          export RELEASE_COOKIE="1234567890123456789"
          export TZDATA_DIR="$PWD/tzdata"
          export MIX_REBAR3="${pkgs.rebar3}/bin/rebar3";
          # Elixir iex shell history https://hexdocs.pm/iex/IEx.html#module-shell-history
          export ERL_AFLAGS="-kernel shell_history enabled"
          export ESBUILD_PATH="${pkgs.lib.getExe pkgs.esbuild}"
          export TAILWINDCSS_PATH="${pkgs.lib.getExe pkgs.tailwindcss_4}"
          # mix deps.get
        '';
        # enterTest = ''
        #   mix test
        # '';
        process.managers.process-compose = {
          port = process_compose_port;
          tui.enable = true;
        };
        services.postgres = {
          enable = true;
          package = pkgs.postgresql;
          listen_addresses = "localhost";
          port = postgres_port;
          initialDatabases = [
            {
              user = "${(releaseName my-env)}_user";
              name = releaseName my-env;
            }
          ];
          initialScript = ''
            CREATE ROLE "${(releaseName my-env)}_user" WITH LOGIN PASSWORD 'your_secure_password_here' SUPERUSER;
          '';
        };
      };
    in
    {
      devenv.shells.default = devenv;
    };
}
