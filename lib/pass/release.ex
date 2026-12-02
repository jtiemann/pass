defmodule Pass.Release do
  @moduledoc "Database operations available in the self-contained production release."
  import Ecto.Query

  def migrate do
    load_app()

    for repo <- Application.fetch_env!(:pass, :ecto_repos) do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end
  end

  def require_owner! do
    load_app()

    {:ok, exists?, _} =
      Ecto.Migrator.with_repo(Pass.Repo, fn repo ->
        repo.exists?(
          from u in Pass.Accounts.User, where: u.role == :owner and not is_nil(u.confirmed_at)
        )
      end)

    unless exists?,
      do: raise("Create and confirm the first owner on localhost before enabling public HTTPS")

    IO.puts("Confirmed owner exists. Public startup may proceed.")
  end

  def check_bootstrap! do
    deployment = Pass.Deployment.settings()

    if deployment.host not in ["localhost", "127.0.0.1"] do
      require_owner!()
    end
  end

  def require_public_install! do
    deployment = Pass.Deployment.settings()

    unless deployment.scheme == "https" and deployment.host not in ["localhost", "127.0.0.1"] do
      raise "Configure PASS_PUBLIC_URL and PHX_HOST for the public HTTPS domain first"
    end

    require_owner!()
  end

  defp load_app do
    Application.ensure_all_started(:ssl)
    Application.ensure_loaded(:pass)
  end
end
