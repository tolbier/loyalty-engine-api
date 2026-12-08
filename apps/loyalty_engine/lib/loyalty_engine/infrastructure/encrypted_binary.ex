defmodule LoyaltyEngine.Infrastructure.EncryptedBinary do
  @moduledoc """
  An Ecto type that stores a binary encrypted with AES-256-GCM (D62), for
  the secrets the platform must read back, such as a partner's webhook
  secret. It uses OTP's `:crypto` directly, with no library.

  Each value is encrypted with a fresh 12-byte IV and stored as a version
  byte, the IV, the 16-byte authentication tag, and the ciphertext. Loading
  a value that was altered, or encrypted under another key, fails instead of
  returning other bytes. The 32-byte key is configured under this module:
  fixed in development and tests, and read from `WEBHOOK_ENCRYPTION_KEY` in
  production.
  """

  use Ecto.Type

  alias LoyaltyEngine.Infrastructure.Config

  @version 1
  @iv_bytes 12
  @tag_bytes 16
  # Binds every value to this format, so a ciphertext of another use does not load.
  @aad "LoyaltyEngine.EncryptedBinary.v1"

  @impl true
  @spec type() :: :binary
  def type, do: :binary

  @impl true
  @spec cast(term()) :: {:ok, binary()} | :error
  def cast(value) when is_binary(value), do: {:ok, value}
  def cast(_value), do: :error

  @impl true
  @spec dump(term()) :: {:ok, binary()} | :error
  def dump(value) when is_binary(value), do: {:ok, encrypt(value)}
  def dump(_value), do: :error

  @impl true
  @spec load(term()) :: {:ok, binary()} | :error
  def load(value) when is_binary(value), do: decrypt(value)
  def load(_value), do: :error

  @doc "Encrypts the plaintext into the stored format, with a fresh IV."
  @spec encrypt(binary()) :: binary()
  def encrypt(plaintext) do
    iv = :crypto.strong_rand_bytes(@iv_bytes)

    {ciphertext, tag} =
      :crypto.crypto_one_time_aead(:aes_256_gcm, key(), iv, plaintext, @aad, @tag_bytes, true)

    <<@version, iv::binary-size(@iv_bytes), tag::binary-size(@tag_bytes), ciphertext::binary>>
  end

  @doc "Decrypts a stored value, or returns `:error` when it was altered or another key made it."
  @spec decrypt(binary()) :: {:ok, binary()} | :error
  def decrypt(
        <<@version, iv::binary-size(@iv_bytes), tag::binary-size(@tag_bytes), ciphertext::binary>>
      ) do
    case :crypto.crypto_one_time_aead(:aes_256_gcm, key(), iv, ciphertext, @aad, tag, false) do
      plaintext when is_binary(plaintext) -> {:ok, plaintext}
      :error -> :error
    end
  end

  def decrypt(_stored), do: :error

  defp key, do: Config.fetch!(__MODULE__, :key)
end
