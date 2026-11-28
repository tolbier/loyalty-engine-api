defmodule LoyaltyEngine.TestTypes do
  @moduledoc """
  Checks the test type convention: every test file declares exactly one module
  tag among `:unit`, `:integration`, and `:http`. Each application's conventions
  test calls `files_without_one_type/1` on its own test directory.
  """

  @types ~w(unit integration http)
  @type_tag ~r/^\s*@moduletag\s+:(#{Enum.join(@types, "|")})\b/m

  @doc "The test types, as tags."
  def types, do: Enum.map(@types, &String.to_atom/1)

  @doc """
  Returns the test files under `test_dir` that declare no type tag or more than
  one, as paths relative to `test_dir`.
  """
  def files_without_one_type(test_dir) do
    test_dir
    |> Path.join("**/*_test.exs")
    |> Path.wildcard()
    |> Enum.reject(&(type_tag_count(&1) == 1))
    |> Enum.map(&Path.relative_to(&1, test_dir))
    |> Enum.sort()
  end

  defp type_tag_count(file) do
    @type_tag |> Regex.scan(File.read!(file)) |> length()
  end
end
