defmodule PassWeb.HealthController do
  use PassWeb, :controller

  def show(conn, _params) do
    case Pass.Repo.query("SELECT 1") do
      {:ok, _} -> json(conn, %{status: "ok"})
      _ -> conn |> put_status(:service_unavailable) |> json(%{status: "unavailable"})
    end
  rescue
    _ -> conn |> put_status(:service_unavailable) |> json(%{status: "unavailable"})
  end
end
