defmodule Pass.EncryptionTest do
  use ExUnit.Case, async: true

  test "the configured authenticated cipher does not decrypt modified ciphertext" do
    ciphers = Application.fetch_env!(:pass, Pass.Encryption.Vault)[:ciphers]
    assert Enum.all?(ciphers, fn {_, {cipher, _}} -> cipher == Cloak.Ciphers.AES.GCM end)
    {:ok, encrypted} = Pass.Encryption.Vault.encrypt("synthetic integrity fixture")
    assert {:ok, "synthetic integrity fixture"} = Pass.Encryption.Vault.decrypt(encrypted)
    size = byte_size(encrypted) - 1
    <<prefix::binary-size(size), last>> = encrypted
    tampered = prefix <> <<Bitwise.bxor(last, 1)>>
    result = Pass.Encryption.Vault.decrypt(tampered)
    refute match?({:ok, value} when is_binary(value), result)
  end
end
