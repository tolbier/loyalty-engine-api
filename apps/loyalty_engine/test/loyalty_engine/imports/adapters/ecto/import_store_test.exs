defmodule LoyaltyEngine.Imports.Adapters.Ecto.ImportStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  alias LoyaltyEngine.Imports.Adapters.Ecto.ImportStore
  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.SqlConstraints

  @partner "00000000-0000-4000-8000-000000000001"

  defp new_import(total_rows) do
    actor = {:user, SqlConstraints.insert_user!("importer@example.com")}
    Import.new(@partner, actor, total_rows)
  end

  defp row(line) do
    %{line: line, record: :operation, customer_reference: "C-1", data: %{amount: line}}
  end

  test "[RM_10_2] stores an import and its rows, pending" do
    assert {:ok, %Import{id: id, public_id: public_id}} =
             ImportStore.insert_import(new_import(2), [row(1), row(2)])

    assert %Import{id: ^id, status: :processing, total_rows: 2} =
             Repo.get_by!(Import, public_id: public_id)

    assert [
             %Row{
               line: 1,
               record: :operation,
               customer_reference: "C-1",
               data: %{"amount" => 1},
               status: :pending,
               reason: nil
             },
             %Row{line: 2}
           ] = Repo.all(from r in Row, where: r.import_id == ^id, order_by: r.id)
  end

  test "[RM_10_2] stores a file of many rows and an amount larger than a bigint" do
    rows = [%{row(1) | data: %{amount: 10 ** 30}} | Enum.map(2..12_000, &row/1)]

    assert {:ok, %Import{id: id}} = ImportStore.insert_import(new_import(12_000), rows)
    assert Repo.aggregate(from(r in Row, where: r.import_id == ^id), :count) == 12_000
  end

  test "[RM_10_2] the database rejects an import without an actor and a failed row without a reason" do
    assert SqlConstraints.error_code(
             "INSERT INTO imports (public_id, partner_id, total_rows, inserted_at, updated_at) " <>
               "VALUES (gen_random_uuid(), $1, 1, now(), now())",
             [Ecto.UUID.dump!(@partner)]
           ) == :check_violation

    {:ok, %Import{id: id}} = ImportStore.insert_import(new_import(1), [row(1)])

    assert SqlConstraints.error_code(
             "UPDATE import_rows SET status = 'failed' WHERE import_id = $1",
             [id]
           ) == :check_violation
  end

  describe "the rows as a queue" do
    defp customer(line) do
      %{line: line, record: :customer, customer_reference: "C-#{line}", data: %{name: "Ada"}}
    end

    defp insert!(rows) do
      {:ok, import} = ImportStore.insert_import(new_import(length(rows)), rows)
      import
    end

    defp pending(limit, except) do
      {:ok, rows} = ImportStore.list_pending(limit, except)
      rows
    end

    test "[RM_10_3] lists the pending customers with their import, oldest first" do
      insert!([customer(1), customer(2), customer(3), row(4)])

      assert [
               %Row{line: 1, data: %{"name" => "Ada"}, import: %Import{partner_id: @partner}},
               %Row{line: 2} = second,
               %Row{line: 3}
             ] = pending(10, [])

      assert [%Row{line: 1}, %Row{line: 3}] = pending(10, [second.id])
      assert [%Row{line: 1}] = pending(1, [])
    end

    test "[RM_10_3] settles rows, which are no longer pending" do
      import = insert!([customer(1), customer(2), customer(3)])
      [first, second, third] = pending(10, [])

      assert :ok = ImportStore.settle([{first, :applied}, {second, {:failed, "email_mismatch"}}])

      assert [%Row{id: id}] = pending(10, [])
      assert id == third.id

      assert [{:applied, nil}, {:failed, "email_mismatch"}, {:pending, nil}] =
               Repo.all(
                 from r in Row,
                   where: r.import_id == ^import.id,
                   order_by: r.line,
                   select: {r.status, r.reason}
               )
    end

    test "[RM_10_3] keeps the outcome of a row already settled" do
      insert!([customer(1)])
      [row] = pending(1, [])

      :ok = ImportStore.settle([{row, :applied}])
      :ok = ImportStore.settle([{row, {:failed, "internal_error"}}])

      assert %Row{status: :applied, reason: nil} = Repo.get!(Row, row.id)
    end
  end
end
