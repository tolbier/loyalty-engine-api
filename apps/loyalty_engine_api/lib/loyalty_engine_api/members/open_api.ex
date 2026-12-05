defmodule LoyaltyEngineApi.Members.OpenApi do
  @moduledoc """
  OpenAPI schemas of the members documents and of the enrolment request
  (D40, D46).
  """

  defmodule Member do
    @moduledoc "OpenAPI schema of a `members` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("members",
          attributes:
            OpenApiSchema.object(%{
              customerReference: %Schema{type: :string, maxLength: 100},
              name: %Schema{type: :string, maxLength: 100},
              email: %Schema{type: :string, format: :email}
            }),
          relationships: %{wallets: OpenApiSchema.to_many("wallets", true)},
          self_link?: true
        )
        | title: "Member"
      },
      struct?: false
    )
  end

  defmodule Included do
    @moduledoc "OpenAPI schema of a resource included in member documents."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.Wallets.OpenApi.Wallet
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{title: "MemberIncluded", oneOf: [Wallet, Account]},
      struct?: false
    )
  end

  defmodule MemberDocument do
    @moduledoc "OpenAPI schema of a document with one member, their wallets, and accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Members.OpenApi.Included
    alias LoyaltyEngineApi.Members.OpenApi.Member

    OpenApiSpex.schema(%{OpenApiSchema.document(Member, Included) | title: "MemberDocument"},
      struct?: false
    )
  end

  defmodule MemberCollection do
    @moduledoc "OpenAPI schema of a document with a page of members, their wallets, and accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Members.OpenApi.Included
    alias LoyaltyEngineApi.Members.OpenApi.Member

    OpenApiSpex.schema(%{OpenApiSchema.collection(Member, Included) | title: "MemberCollection"},
      struct?: false
    )
  end

  defmodule Enrolment do
    @moduledoc "OpenAPI schema of the request document that enrols a member."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.request("members", %Schema{
          type: :object,
          required: [:customerReference, :name, :email],
          properties: %{
            customerReference: %Schema{type: :string, maxLength: 100, example: "CUST-0042"},
            name: %Schema{type: :string, maxLength: 100, example: "Ada Lovelace"},
            email: %Schema{type: :string, format: :email, example: "ada@example.com"}
          }
        })
        | title: "MemberEnrolment"
      },
      struct?: false
    )
  end
end
