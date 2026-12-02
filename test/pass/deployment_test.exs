defmodule Pass.DeploymentTest do
  use ExUnit.Case, async: true

  defp settings(values), do: Pass.Deployment.settings(&Map.get(values, &1))

  test "local mailbox needs no provider and uses the exact WebAuthn origin" do
    config = settings(%{"PASS_PUBLIC_URL" => "http://localhost:4100", "PASS_MAILER" => "mailpit"})
    assert config.host == "localhost"
    assert config.port == 4100
    assert config.origin == "http://localhost:4100"
    assert config.mailer[:adapter] == Swoosh.Adapters.Mailpit
  end

  test "public deployment requires HTTPS and real mail delivery" do
    config =
      settings(%{
        "PASS_PUBLIC_URL" => "https://vault.example.com",
        "PHX_HOST" => "vault.example.com",
        "RESEND_API_KEY" => "synthetic-test-key",
        "PASS_MAIL_FROM" => "pass@example.com"
      })

    assert config.scheme == "https"
    assert config.mailer[:adapter] == Swoosh.Adapters.Resend
    assert config.sender == "pass@example.com"

    for values <- [
          %{"PASS_PUBLIC_URL" => "http://vault.example.com", "PASS_MAILER" => "mailpit"},
          %{"PASS_PUBLIC_URL" => "https://vault.example.com", "PASS_MAILER" => "mailpit"},
          %{"PASS_PUBLIC_URL" => "https://vault.example.com"},
          %{"PASS_PUBLIC_URL" => "https://vault.example.com/path", "RESEND_API_KEY" => "test"},
          %{
            "PASS_PUBLIC_URL" => "https://user:password@vault.example.com",
            "RESEND_API_KEY" => "test"
          },
          %{
            "PASS_PUBLIC_URL" => "https://vault.example.com",
            "PHX_HOST" => "other.example.com",
            "RESEND_API_KEY" => "test"
          }
        ] do
      assert_raise RuntimeError, fn -> settings(values) end
    end
  end
end
