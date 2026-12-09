defmodule LoyaltyEngineApi.MemberEmails.OpenApi do
  @moduledoc "OpenAPI schemas of a member's other emails and their verification (D67)."

  defmodule EmailRequest do
    @moduledoc "OpenAPI schema of the request to add another email."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "emails",
          OpenApiSchema.object(%{email: %Schema{type: :string, format: :email}})
        )
        | title: "EmailRequest"
      },
      struct?: false
    )
  end

  defmodule EmailAccepted do
    @moduledoc "OpenAPI schema of the answer to a request to add another email."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{meta: OpenApiSchema.object(%{message: %Schema{type: :string}})})
        | title: "EmailAccepted"
      },
      struct?: false
    )
  end

  defmodule VerificationRequest do
    @moduledoc "OpenAPI schema of the request that verifies an email with its token."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "emailVerifications",
          OpenApiSchema.object(%{
            token: %Schema{type: :string, description: "The token of the emailed link"}
          })
        )
        | title: "EmailVerificationRequest"
      },
      struct?: false
    )
  end
end
