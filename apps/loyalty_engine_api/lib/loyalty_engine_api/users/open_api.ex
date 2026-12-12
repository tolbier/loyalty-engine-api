defmodule LoyaltyEngineApi.Users.OpenApi do
  @moduledoc "OpenAPI schemas of the current user, their personal tokens, and sign-in (D40, D42)."

  defmodule User do
    @moduledoc "OpenAPI schema of a `users` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("users",
          attributes:
            OpenApiSchema.object(%{
              email: %Schema{type: :string, format: :email},
              roles: %Schema{
                type: :array,
                items: %Schema{type: :string, enum: ["operator", "partner_user", "member"]},
                description: "The roles of the user; `member` once they signed in as a member"
              }
            }),
          self_link?: true
        )
        | title: "User"
      },
      struct?: false
    )
  end

  defmodule PersonalToken do
    @moduledoc "OpenAPI schema of a `personalTokens` resource, without its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("personalTokens",
          attributes:
            OpenApiSchema.object(%{
              name: %Schema{type: :string, maxLength: 100},
              insertedAt: %Schema{type: :string, format: :"date-time"},
              expiresAt: %Schema{
                type: :string,
                format: :"date-time",
                description: "When the token stops authenticating"
              }
            })
        )
        | title: "PersonalToken"
      },
      struct?: false
    )
  end

  defmodule CreatedPersonalToken do
    @moduledoc "OpenAPI schema of a new `personalTokens` resource, with its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("personalTokens",
          attributes:
            OpenApiSchema.object(%{
              name: %Schema{type: :string, maxLength: 100},
              insertedAt: %Schema{type: :string, format: :"date-time"},
              expiresAt: %Schema{
                type: :string,
                format: :"date-time",
                description: "When the token stops authenticating"
              },
              token: %Schema{type: :string, description: "The secret, shown only once"}
            })
        )
        | title: "CreatedPersonalToken"
      },
      struct?: false
    )
  end

  defmodule UserDocument do
    @moduledoc "OpenAPI schema of a document with the current user."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Users.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(
          %{
            data: OpenApi.User,
            meta:
              OpenApiSchema.object(%{
                csrfToken: %Schema{
                  type: :string,
                  description: "Send it in X-CSRF-Token with the cookie to change state"
                }
              })
          },
          [:meta]
        )
        | title: "UserDocument"
      },
      struct?: false
    )
  end

  defmodule TokenDocument do
    @moduledoc "OpenAPI schema of a document with a new personal token."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Users.OpenApi

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: OpenApi.CreatedPersonalToken})
        | title: "PersonalTokenDocument"
      },
      struct?: false
    )
  end

  defmodule TokenCollection do
    @moduledoc "OpenAPI schema of a document with the personal tokens of the user."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Users.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: %Schema{type: :array, items: OpenApi.PersonalToken}})
        | title: "PersonalTokenCollection"
      },
      struct?: false
    )
  end

  defmodule TokenCreation do
    @moduledoc "OpenAPI schema of the request that creates a personal token."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "personalTokens",
          OpenApiSchema.object(
            %{
              name: %Schema{type: :string, maxLength: 100},
              expiresInDays: %Schema{
                type: :integer,
                minimum: 1,
                description:
                  "The days the token lasts, at most 30 by default; when not given, " <>
                    "24 hours by default. See GET /api/v1/settings"
              }
            },
            [:expiresInDays]
          )
        )
        | title: "PersonalTokenCreation"
      },
      struct?: false
    )
  end

  defmodule SignInLinkRequest do
    @moduledoc "OpenAPI schema of the request for a sign-in link."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "signInLinks",
          OpenApiSchema.object(%{email: %Schema{type: :string, format: :email}})
        )
        | title: "SignInLinkRequest"
      },
      struct?: false
    )
  end

  defmodule SignInLinkAccepted do
    @moduledoc "OpenAPI schema of the answer to a request for a sign-in link."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{meta: OpenApiSchema.object(%{message: %Schema{type: :string}})})
        | title: "SignInLinkAccepted"
      },
      struct?: false
    )
  end

  defmodule SessionCreation do
    @moduledoc "OpenAPI schema of the request that signs in with the token of a link."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "sessions",
          OpenApiSchema.object(%{
            token: %Schema{type: :string, description: "The token of the emailed link"}
          })
        )
        | title: "SessionCreation"
      },
      struct?: false
    )
  end

  defmodule InvitedUser do
    @moduledoc "OpenAPI schema of a `users` resource of a partner, without a link."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("users",
          attributes:
            OpenApiSchema.object(%{
              email: %Schema{type: :string, format: :email},
              roles: %Schema{type: :array, items: %Schema{type: :string, enum: ["partner_user"]}}
            })
        )
        | title: "InvitedUser"
      },
      struct?: false
    )
  end

  defmodule InvitedUserDocument do
    @moduledoc "OpenAPI schema of a document with a user invited to a partner."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Users.OpenApi

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: OpenApi.InvitedUser}) | title: "InvitedUserDocument"},
      struct?: false
    )
  end

  defmodule PartnerUserCollection do
    @moduledoc "OpenAPI schema of a document with the users of a partner."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Users.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: %Schema{type: :array, items: OpenApi.InvitedUser}})
        | title: "PartnerUserCollection"
      },
      struct?: false
    )
  end

  defmodule UserInvitation do
    @moduledoc "OpenAPI schema of a request to invite a colleague to the partner."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "users",
          OpenApiSchema.object(%{email: %Schema{type: :string, format: :email}})
        )
        | title: "UserInvitation"
      },
      struct?: false
    )
  end
end
