defmodule LoyaltyEngine.Imports.PipelineTest do
  # The pipeline's processes share the test's connection and its doubles.
  use LoyaltyEngine.DataCase, async: false

  @moduletag :integration

  import ExUnit.CaptureLog
  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]
  import Mox

  alias LoyaltyEngine.Imports.Adapters.Ecto.ImportStore
  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Pipeline
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Imports.RowQueueMock
  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore
  alias LoyaltyEngine.SqlConstraints

  setup :set_mox_global

  # The enrolment notifier's double has no stub, so a notice fails the test.
  setup do
    for adapter <- [ImportStore, MemberStore, WalletStore, PartnerStore],
        do: stub_with_adapter(adapter)

    %{partner: Partners.demo_partner_id()}
  end

  defp customer(line, reference, email, name \\ "Ada") do
    %{
      line: line,
      record: :customer,
      customer_reference: reference,
      data: %{name: name, email: email}
    }
  end

  defp import!(partner, rows) do
    user = SqlConstraints.insert_user!("importer#{System.unique_integer([:positive])}@x.example")

    {:ok, import} =
      ImportStore.insert_import(Import.new(partner, {:user, user}, length(rows)), rows)

    import
  end

  # Runs the function with the pipeline, which stops before the test ends and
  # its doubles with it.
  defp with_pipeline(fun) do
    start_supervised!({Pipeline, poll_interval: 10, batch_timeout: 10})
    fun.()
    stop_supervised!(Pipeline)
  end

  # The status and reason of each row, by line.
  defp outcomes(import) do
    Repo.all(
      from r in Row,
        where: r.import_id == ^import.id,
        order_by: r.line,
        select: {r.status, r.reason}
    )
  end

  # Waits until the database has the outcomes, up to two seconds.
  defp assert_outcomes(import, expected, tries \\ 200) do
    actual = outcomes(import)

    if actual != expected and tries > 0 do
      Process.sleep(10)
      assert_outcomes(import, expected, tries - 1)
    else
      assert actual == expected
    end
  end

  test "[RM_10_3] a pending customer enrols an unknown customer", %{partner: partner} do
    import = import!(partner, [customer(1, "C-1", "ada@example.com")])
    with_pipeline(fn -> assert_outcomes(import, [{:applied, nil}]) end)

    assert {:ok, %{entries: [%{customer_reference: "C-1", name: "Ada"}]}} =
             Members.list_members(partner, %{})

    assert SqlConstraints.count("wallets") == 1
  end

  test "[RM_10_3] a failed row does not stop the others, and the operations wait", %{
    partner: partner
  } do
    operation = %{
      line: 4,
      record: :operation,
      customer_reference: "C-1",
      data: %{operation_id: "op-1", type: "earn", currency: "DEMO", amount: 5}
    }

    import =
      import!(partner, [
        customer(1, "C-1", "ada@example.com"),
        customer(2, "C-2", "nope"),
        customer(3, "C-3", "bob@example.com"),
        operation
      ])

    with_pipeline(fn ->
      assert_outcomes(import, [
        {:applied, nil},
        {:failed, "email_invalid_format"},
        {:applied, nil},
        {:pending, nil}
      ])
    end)
  end

  test "[RM_10_3] applies the rows of a customer in the order of the file", %{partner: partner} do
    names = for n <- 1..30, do: "Name #{n}"

    rows =
      for {name, line} <- Enum.with_index(names, 1),
          do: customer(line, "C-1", "ada@example.com", name)

    import = import!(partner, rows)
    with_pipeline(fn -> assert_outcomes(import, List.duplicate({:applied, nil}, 30)) end)
    assert {:ok, %{entries: [%{name: "Name 30"}]}} = Members.list_members(partner, %{})
  end

  test "[RM_10_3] a customer applied but not stored as such is applied again", %{
    partner: partner
  } do
    import = import!(partner, [customer(1, "C-1", "ada@example.com")])
    test = self()

    # The first batch is not stored, and the next ones are.
    expect(RowQueueMock, :settle, fn _outcomes ->
      send(test, :not_stored)
      raise "the database went away"
    end)

    # An expectation drops the stub set before it.
    stub_with_adapter(ImportStore)

    log =
      capture_log(fn ->
        with_pipeline(fn -> assert_outcomes(import, [{:applied, nil}]) end)
      end)

    assert_received :not_stored
    assert log =~ "the database went away"
    assert SqlConstraints.count("members") == 1
    assert SqlConstraints.count("enrolments") == 1
  end

  test "[RM_10_3] takes the rows of an import that arrives while it runs", %{partner: partner} do
    with_pipeline(fn ->
      first = import!(partner, [customer(1, "C-1", "ada@example.com")])
      assert_outcomes(first, [{:applied, nil}])

      second = import!(partner, [customer(1, "C-2", "bob@example.com")])
      assert_outcomes(second, [{:applied, nil}])
    end)
  end
end
