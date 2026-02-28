defmodule PhoenixHidrawError.Repo do
  use Ecto.Repo,
    otp_app: :phoenix_hidraw_error,
    adapter: Ecto.Adapters.Postgres
end
