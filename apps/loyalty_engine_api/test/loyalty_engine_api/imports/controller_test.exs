defmodule LoyaltyEngineApi.Imports.ControllerTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Audit
  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Identity.Adapters.Ecto.ApiKeyStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.TokenStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.UserStore
  alias LoyaltyEngine.Imports
  alias LoyaltyEngine.Imports.Adapters.Ecto.ImportStore
  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore

  @media_type "application/vnd.api+json"

  @file_content """
  {"record":"customer","customerReference":"C-1","name":"Ada","email":"ada@example.com"}
  {"record":"operation","customerReference":"C-1","operationId":"op-1","type":"earn","currency":"PRM","amount":50}
  """

  setup do
    for adapter <- [UserStore, TokenStore, ApiKeyStore, PartnerStore, ImportStore],
        do: stub_with_adapter(adapter)

    {:ok, %{public_id: partner}} =
      Partners.register(%{name: "Imports #{System.unique_integer([:positive])}"})

    {:ok, user} = Identity.register_user(%{email: "ada@imports.example", partner_id: partner})
    {:ok, %{secret: token}} = Identity.create_personal_token(user, %{name: "tests"})

    %{partner: partner, user: user, token: token}
  end

  defp bearer(secret), do: put_req_header(build_conn(), "authorization", "Bearer " <> secret)

  defp upload(conn, content, content_type \\ "application/jsonl") do
    conn |> put_req_header("content-type", content_type) |> post(~p"/api/v1/imports", content)
  end

  defp document(conn, status) do
    assert_documented(conn)
    assert get_resp_header(conn, "content-type") == [@media_type]
    conn |> response(status) |> Jason.decode!()
  end

  defp error(conn, status) do
    assert %{"errors" => [error]} = document(conn, status)
    error
  end

  defp stored_import(id), do: Repo.get_by!(Import, public_id: id)

  test "[RM_10_2] a partner user's file answers 202 and leaves its rows pending", context do
    conn = context.token |> bearer() |> upload(@file_content)

    assert %{
             "data" => %{
               "type" => "imports",
               "id" => id,
               "attributes" => %{
                 "status" => "processing",
                 "totalRows" => 2,
                 "insertedAt" => _inserted_at
               }
             }
           } = document(conn, 202)

    %{partner: partner, user: %{public_id: user_id}} = context
    assert %Import{partner_id: ^partner, acted_by_user_id: ^user_id} = stored_import(id)
    assert [%Row{status: :pending}, %Row{status: :pending}] = Repo.all(Row)
  end

  test "[RM_10_2] an API key uploads a file for its partner", %{partner: partner, user: user} do
    {:ok, %{api_key: api_key, secret: secret}} =
      Identity.create_api_key(user, partner, %{name: "shop"})

    key_id = api_key.public_id

    assert %{"data" => %{"id" => id}} =
             secret |> bearer() |> upload(@file_content) |> document(202)

    assert %Import{partner_id: ^partner, acted_by_api_key_id: ^key_id} = stored_import(id)
  end

  test "[RM_10_2] an operator uploads a file for the partner they name", %{partner: partner} do
    {:ok, operator} = Identity.register_user(%{email: "op@imports.example", operator: true})
    {:ok, %{secret: token}} = Identity.create_personal_token(operator, %{name: "tests"})

    assert %{"code" => "partner_required"} =
             token |> bearer() |> upload(@file_content) |> error(400)

    assert %{"data" => %{"id" => id}} =
             token
             |> bearer()
             |> put_req_header("x-partner-id", partner)
             |> upload(@file_content)
             |> document(202)

    assert %Import{partner_id: ^partner} = stored_import(id)
  end

  test "[RM_10_2] requires credentials" do
    assert build_conn() |> upload(@file_content) |> document(401)
  end

  test "[RM_10_2] records the upload in the audit log", %{partner: partner, token: token} do
    assert %{"data" => %{"id" => id}} =
             token |> bearer() |> upload(@file_content) |> document(202)

    assert {:ok, %{entries: [entry]}} = Audit.list_entries(%{}, %{partner_id: partner})

    assert %{action: :import_created, subject_type: :import, subject_id: ^id} = entry
    assert entry.details == %{"total_rows" => 2}
  end

  test "[RM_10_2] rejects an invalid line, naming it, and stores nothing", context do
    content = @file_content <> ~s({"record":"customer","customerReference":"C-2"})

    assert %{"code" => "customer_after_operation", "detail" => "line 3: " <> _detail} =
             context.token |> bearer() |> upload(content) |> error(422)

    assert Repo.aggregate(Import, :count) == 0
    assert {:ok, %{entries: []}} = Audit.list_entries(%{}, %{partner_id: context.partner})
  end

  test "[RM_10_2] names each reason to reject a file", %{token: token} do
    for {content, code} <- [
          {"", "empty_file"},
          {"{", "invalid_json"},
          {"{}", "unknown_record"},
          {~s({"record":"customer"}), "invalid_field"}
        ] do
      assert %{"code" => ^code} = token |> bearer() |> upload(content) |> error(422)
    end
  end

  test "[RM_10_2] answers 413 to a file over 10 MB or 50,000 lines", %{token: token} do
    too_large = String.duplicate(" ", Imports.max_bytes() + 1)
    assert %{"code" => "file_too_large"} = token |> bearer() |> upload(too_large) |> error(413)

    too_long = String.duplicate("{}\n", 50_001)
    assert %{"code" => "too_many_lines"} = token |> bearer() |> upload(too_long) |> error(413)
  end

  test "[RM_10_2] takes only JSON Lines, which no other route takes", %{token: token} do
    assert token |> bearer() |> upload(@file_content, @media_type) |> response(415)

    assert token
           |> bearer()
           |> put_req_header("content-type", "application/jsonl")
           |> post(~p"/api/v1/members", @file_content)
           |> response(415)
  end

  test "[RM_10_2] rejects query parameters", %{token: token} do
    assert token
           |> bearer()
           |> put_req_header("content-type", "application/jsonl")
           |> post("/api/v1/imports?name=x", @file_content)
           |> document(400)
  end
end
