unless System.get_env("PASS_INSTALLER_SMOKE") == "true" do
  raise "Installer fixtures are restricted to the isolated smoke-test Compose project"
end

defmodule Pass.InstallerSmoke do
  import Ecto.Query
  alias Pass.{Repo, Accounts, Vault}

  def seed do
    if Repo.exists?(Accounts.User), do: raise("Smoke database must be empty")
    {:ok, user} = Accounts.register_user(%{email: "installer@example.test"})
    {:ok, user} = Repo.update(Ecto.Changeset.change(user, confirmed_at: DateTime.utc_now(:second)))
    {:ok, asset} = Vault.create_asset(Accounts.Scope.for_user(user), %{name: "INSTALLER-SYNTHETIC", category: :other})
    {:ok, _} = Vault.create_credential(asset, %{label: "Synthetic", secret: "SYNTHETIC-INSTALLER-SECRET"})
    {:ok, _} = Vault.create_document(asset, %{filename: "synthetic.bin", byte_size: 5, data: <<0, 1, 128, 254, 255>>})
    {:ok, _} = Accounts.deliver_login_instructions(user, fn token -> "http://localhost:14200/users/log-in/#{token}" end)
    verify()
  end

  def verify do
    asset = Repo.one!(from a in Vault.Asset, where: a.name == "INSTALLER-SYNTHETIC")
    [credential] = Vault.list_credentials(asset)
    unless credential.secret == "SYNTHETIC-INSTALLER-SECRET", do: raise("Credential did not decrypt")
    document = Repo.one!(from d in Vault.Document, where: d.asset_id == ^asset.id)
    unless document.data == <<0, 1, 128, 254, 255>>, do: raise("Document did not decrypt")
    %{rows: [[stored]]} = Repo.query!("SELECT secret FROM credentials WHERE id=$1", [Ecto.UUID.dump!(credential.id)])
    if stored == "SYNTHETIC-INSTALLER-SECRET", do: raise("Credential was stored in plaintext")
    IO.puts("Synthetic owner, encrypted credential and document verified; no secret values printed.")
  end
end
