defmodule Pass.Deployment do
  @moduledoc "Validates production origin and email settings without exposing secret values."

  def settings(get_env \\ &System.get_env/1) do
    public_url = get_env.("PASS_PUBLIC_URL") || "https://#{get_env.("PHX_HOST") || "example.com"}"
    uri = URI.parse(public_url)
    local? = uri.host in ["localhost", "127.0.0.1"]

    unless uri.scheme in ["http", "https"] and is_binary(uri.host) and uri.host != "" and
             uri.port in 1..65535 and uri.path in [nil, "", "/"] and is_nil(uri.query) and
             is_nil(uri.fragment) and is_nil(uri.userinfo) and (uri.scheme == "https" or local?) do
      raise "PASS_PUBLIC_URL must be an HTTPS origin, or an HTTP localhost origin"
    end

    if get_env.("PHX_HOST") not in [nil, uri.host] do
      raise "PHX_HOST must match the host in PASS_PUBLIC_URL"
    end

    sender = get_env.("PASS_MAIL_FROM") || "pass@localhost.test"

    unless Regex.match?(~r/^[^\s@<>]+@[^\s@<>]+$/, sender) do
      raise "PASS_MAIL_FROM must be a sender email address"
    end

    mailer =
      case get_env.("PASS_MAILER") || "resend" do
        "mailpit" when local? ->
          [
            adapter: Swoosh.Adapters.Mailpit,
            base_url: get_env.("MAILPIT_BASE_URL") || "http://mailpit:8025"
          ]

        "resend" ->
          key = get_env.("RESEND_API_KEY")
          if key in [nil, ""], do: raise("RESEND_API_KEY is required for real email delivery")
          [adapter: Swoosh.Adapters.Resend, api_key: key]

        _ ->
          raise "Use PASS_MAILER=mailpit only on localhost, or configure PASS_MAILER=resend"
      end

    %{
      host: uri.host,
      scheme: uri.scheme,
      port: uri.port,
      origin: String.trim_trailing(public_url, "/"),
      mailer: mailer,
      sender: sender
    }
  end
end
