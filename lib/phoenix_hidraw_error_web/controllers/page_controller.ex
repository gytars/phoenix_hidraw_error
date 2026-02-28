defmodule PhoenixHidrawErrorWeb.PageController do
  use PhoenixHidrawErrorWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
