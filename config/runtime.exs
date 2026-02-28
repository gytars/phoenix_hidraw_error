import Config

defmodule Util do
  def random_string(length) do
    :crypto.strong_rand_bytes(length) |> Base.encode64() |> binary_part(0, length)
  end

  def to_integer(nil), do: nil
  def to_integer(str), do: String.to_integer(str)

  def validate_namespace!(nil), do: nil
  def validate_namespace!(""), do: nil

  def validate_namespace!(ns) when is_binary(ns) do
    case String.contains?(ns, "/") do
      true -> raise "MQTT_NAMESPACE must not contain '/'"
      false -> ns
    end
  end

  def parse_check_origin!("true"), do: true
  def parse_check_origin!("false"), do: false
  def parse_check_origin!(hosts) when is_binary(hosts), do: String.split(hosts, ",")
  def parse_check_origin!(hosts), do: raise("Invalid check_origin option: #{inspect(hosts)}")

  def choose_http_binding_address() do
    port = Util.get_env("PORT", prod: "4000", dev: "4000", test: "4002")
    defaults = [transport_options: [socket_opts: [:inet6]], port: port]

    case System.get_env("HTTP_BINDING_ADDRESS", "") do
      "" ->
        defaults

      address ->
        case :inet.parse_address(to_charlist(address)) do
          {:ok, ip} ->
            [ip: ip, port: port]

          {:error, reason} ->
            case String.at(address, 0) do
              "/" ->
                [
                  ip: {:local, address},
                  port: 0,
                  transport_options: [
                    post_listen_callback: fn _ ->
                      File.chmod!(
                        address,
                        System.get_env("SOCKET_PERM", "755") |> String.to_integer(8)
                      )
                    end
                  ]
                ]

              _ ->
                IO.puts("Cannot parse HTTP_BINDING_ADDRESS '#{address}': #{inspect(reason)}")
                defaults
            end
        end
    end
  end

  def fetch_env!(varname, defaults \\ []) do
    case config_env() do
      :prod -> System.fetch_env!(varname)
      env -> System.get_env(varname, defaults[env] || defaults[:all])
    end
  end

  def get_env(varname, defaults \\ []) do
    System.get_env(varname, defaults[config_env()])
  end
end

maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

case System.get_env("DATABASE_SOCKET_DIR") do
  nil ->
    config :phoenix_hidraw_error, PhoenixHidrawError.Repo,
      username: Util.fetch_env!("DATABASE_USER", all: "postgres"),
      password: Util.fetch_env!("DATABASE_PASS", all: "postgres"),
      hostname: Util.fetch_env!("DATABASE_HOST", all: "localhost"),
      port: System.get_env("DATABASE_PORT", "5432")

  socket_dir ->
    config :phoenix_hidraw_error, PhoenixHidrawError.Repo,
      socket_dir: socket_dir,
      port: System.get_env("DATABASE_PORT", "5432")
end

config :phoenix_hidraw_error, PhoenixHidrawError.Repo,
  pool_size: System.get_env("DATABASE_POOL_SIZE", "10") |> String.to_integer(),
  timeout: System.get_env("DATABASE_TIMEOUT", "60000") |> String.to_integer(),
  database:
    Util.fetch_env!("DATABASE_NAME",
      dev: "phoenix_hidraw_error_dev",
      test: "phoenix_hidraw_error_test"
    )

case System.get_env("DATABASE_SSL") do
  "true" ->
    ca_cert_file =
      System.get_env("DATABASE_SSL_CA_CERT_FILE") || raise "DATABASE_SSL_CA_CERT_FILE must be set"

    config :phoenix_hidraw_error, PhoenixHidrawError.Repo,
      ssl: true,
      ssl_opts: [
        verify: :verify_peer,
        cacertfile: ca_cert_file
      ]

  "noverify" ->
    config :phoenix_hidraw_error, PhoenixHidrawError.Repo,
      ssl: true,
      ssl_opts: [
        server_name_indication:
          to_charlist(
            System.get_env("DATABASE_SSL_SNI") ||
              Util.fetch_env!("DATABASE_HOST", all: "localhost")
          ),
        verify: :verify_none
      ]

  _false ->
    config :phoenix_hidraw_error, PhoenixHidrawError.Repo, ssl: false
end

if System.get_env("DATABASE_IPV6") == "true" do
  config :phoenix_hidraw_error, PhoenixHidrawError.Repo, socket_options: [:inet6]
end

port = String.to_integer(System.get_env("PORT") || "4000")

config :phoenix_hidraw_error, PhoenixHidrawErrorWeb.Endpoint,
  # http: Util.choose_http_binding_address(),
  http: [
    # Enable IPv6 and bind on all interfaces.
    # Set it to  {0, 0, 0, 0, 0, 0, 0, 1} for local network only access.
    # See the documentation on https://hexdocs.pm/bandit/Bandit.html#t:options/0
    # for details about using IPv6 vs IPv4 and loopback vs public addresses.
    ip: {0, 0, 0, 0, 0, 0, 0, 0},
    port: port
  ],
  url: [
    host: System.get_env("VIRTUAL_HOST", "localhost"),
    path: System.get_env("URL_PATH", "/"),
    port: 80
  ],
  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base: System.get_env("SECRET_KEY_BASE", Util.random_string(64)),
  live_view: [signing_salt: System.get_env("SIGNING_SALT", Util.random_string(8))],
  check_origin: System.get_env("CHECK_ORIGIN", "false") |> Util.parse_check_origin!()

config :tzdata, :data_dir, System.get_env("TZDATA_DIR", "/tmp")

config :tzdata,
       :data_dir,
       Path.join([Application.app_dir(:phoenix_hidraw_error), "priv", "tzdata"])
