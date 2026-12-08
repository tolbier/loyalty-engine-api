defmodule LoyaltyEngine.Identity.UseCases.ManageDemoLinks do
  @moduledoc """
  Use case of the release console that makes and deletes the permanent demo
  links of operators (D65). A demo link signs in as its operator any number
  of times and never expires, while `demo_links_enabled` is on; only its
  hash is stored, and its URL, the configured `sign_in_url` with the token in
  its fragment as an emailed link's, is returned once.

  Making one for an email registers an operator, or gives the role to a user
  of no role, and replaces the link the operator had. A partner user's email
  answers `:email_taken`, as an operator's invitation does (D64).
  """

  alias LoyaltyEngine.Identity.Ports.DemoLinkManager
  alias LoyaltyEngine.Identity.Ports.OperatorRoster
  alias LoyaltyEngine.Identity.Ports.SignInLinkIssuer
  alias LoyaltyEngine.Identity.Ports.UserRegistrar
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Transaction

  @typedoc "A demo link's operator and its URL, shown only now."
  @type created :: %{user: User.t(), url: String.t()}

  @typedoc "Why a demo link was not made."
  @type error :: {:invalid, User.errors()} | :email_taken

  @doc "Makes the operator of the email a demo link, replacing theirs."
  @spec create(term()) :: {:ok, created()} | {:error, error()}
  def create(email) do
    changeset = User.registration_changeset(%{email: email, operator: true})

    if changeset.valid?,
      do: Transaction.run(fn -> create_for(changeset) end),
      else: {:error, {:invalid, User.error_codes(changeset)}}
  end

  @doc "Deletes the demo link of the user with the email."
  @spec delete(String.t()) :: :ok | {:error, :not_found}
  def delete(email) when is_binary(email) do
    with {:ok, user} <- sign_in_link_issuer().fetch_user_by_email(String.trim(email)),
         do: demo_link_manager().delete_demo_link(user)
  end

  @doc "Whether demo links sign in, as `DEMO_LINKS_ENABLED` says."
  @spec enabled?() :: boolean()
  def enabled?, do: config(:demo_links_enabled) == true

  defp create_for(changeset) do
    with {:ok, operator} <- operator_of(changeset) do
      {secret, hash} = UserToken.generate()
      :ok = demo_link_manager().replace_demo_link(operator, hash)
      {:ok, %{user: operator, url: config(:sign_in_url) <> "#token=" <> secret}}
    end
  end

  # The operator of the email: an existing one, a user of no role made one,
  # or a new one. Granting comes first, since a rejected insert would abort
  # the transaction.
  defp operator_of(changeset) do
    email = Ecto.Changeset.get_change(changeset, :email)

    case operator_roster().grant_operator(email) do
      {:ok, operator} -> {:ok, operator}
      {:error, :not_found} -> user_registrar().register(changeset)
      {:error, :email_taken} -> existing_operator(email)
    end
  end

  defp existing_operator(email) do
    case sign_in_link_issuer().fetch_user_by_email(email) do
      {:ok, %User{operator: true} = operator} -> {:ok, operator}
      _partner_user -> {:error, :email_taken}
    end
  end

  @spec demo_link_manager() :: DemoLinkManager.t()
  defp demo_link_manager, do: config(:demo_link_manager)

  @spec operator_roster() :: OperatorRoster.t()
  defp operator_roster, do: config(:operator_roster)

  @spec sign_in_link_issuer() :: SignInLinkIssuer.t()
  defp sign_in_link_issuer, do: config(:sign_in_link_issuer)

  @spec user_registrar() :: UserRegistrar.t()
  defp user_registrar, do: config(:user_registrar)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
