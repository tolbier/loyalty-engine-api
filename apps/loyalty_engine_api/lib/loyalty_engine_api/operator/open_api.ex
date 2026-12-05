defmodule LoyaltyEngineApi.Operator.OpenApi do
  @moduledoc "OpenAPI schemas of the operator's views of partners and members (D49)."

  defmodule Partner do
    @moduledoc "OpenAPI schema of a `partners` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("partners",
          attributes:
            OpenApiSchema.object(%{
              name: %Schema{type: :string, maxLength: 100},
              memberCount: %Schema{type: :integer, minimum: 0}
            }),
          relationships: %{programs: OpenApiSchema.to_many("programs")},
          self_link?: true
        )
        | title: "Partner",
          description: "A partner, its programs, and the number of members it enrolled"
      },
      struct?: false
    )
  end

  defmodule PartnerDocument do
    @moduledoc "OpenAPI schema of a document with one partner and its programs."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Operator.OpenApi.Partner
    alias LoyaltyEngineApi.Programs.OpenApi.Program

    OpenApiSpex.schema(%{OpenApiSchema.document(Partner, Program) | title: "PartnerDocument"},
      struct?: false
    )
  end

  defmodule PartnerCollection do
    @moduledoc "OpenAPI schema of a document with a page of partners and their programs."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Operator.OpenApi.Partner
    alias LoyaltyEngineApi.Programs.OpenApi.Program

    OpenApiSpex.schema(%{OpenApiSchema.collection(Partner, Program) | title: "PartnerCollection"},
      struct?: false
    )
  end

  defmodule Member do
    @moduledoc "OpenAPI schema of a `members` resource as the operator sees it."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    enrolment =
      OpenApiSchema.object(%{
        partnerId: %Schema{type: :string, format: :uuid},
        partnerName: %Schema{type: :string},
        customerReference: %Schema{type: :string},
        name: %Schema{type: :string}
      })

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("members",
          attributes:
            OpenApiSchema.object(%{
              email: %Schema{type: :string, format: :email},
              enrolments: %Schema{type: :array, items: enrolment}
            }),
          relationships: %{wallets: OpenApiSchema.to_many("wallets")},
          self_link?: true
        )
        | title: "OperatorMember",
          description: "A member with every enrolment, as the operator sees them"
      },
      struct?: false
    )
  end

  defmodule MemberDocument do
    @moduledoc "OpenAPI schema of a document with one member, their wallets, and accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Members.OpenApi.Included
    alias LoyaltyEngineApi.Operator.OpenApi.Member

    OpenApiSpex.schema(
      %{OpenApiSchema.document(Member, Included) | title: "OperatorMemberDocument"},
      struct?: false
    )
  end

  defmodule MemberCollection do
    @moduledoc "OpenAPI schema of a document with a page of members, their wallets, and accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Members.OpenApi.Included
    alias LoyaltyEngineApi.Operator.OpenApi.Member

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(Member, Included) | title: "OperatorMemberCollection"},
      struct?: false
    )
  end
end
