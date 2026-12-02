defmodule PassWeb.HealthControllerTest do
  use PassWeb.ConnCase, async: true

  test "readiness is public and contains no vault information", %{conn: conn} do
    conn = get(conn, ~p"/health")
    assert json_response(conn, 200) == %{"status" => "ok"}
  end
end
