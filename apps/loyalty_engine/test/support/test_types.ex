defmodule LoyaltyEngine.TestTypes do
  @moduledoc """
  Checks the test type convention: every test module declares exactly one module
  tag among `:unit`, `:integration`, and `:http`. Each application's conventions
  test calls `files_without_one_type/1` on its own test directory.

  Each file is parsed, not searched as text, so every `defmodule` of a file is
  checked on its own and text inside strings or heredocs does not count.
  """

  @types [:unit, :integration, :http]

  @doc "The test types, as tags."
  def types, do: @types

  @doc """
  Returns the test files under `test_dir` with a module that declares no type
  tag or more than one, as sorted paths relative to `test_dir`.
  """
  def files_without_one_type(test_dir) do
    test_dir
    |> Path.join("**/*_test.exs")
    |> Path.wildcard()
    |> Enum.reject(&one_type_per_module?/1)
    |> Enum.map(&Path.relative_to(&1, test_dir))
    |> Enum.sort()
  end

  defp one_type_per_module?(file) do
    modules = file |> File.read!() |> Code.string_to_quoted!(file: file) |> module_bodies()
    modules != [] and Enum.all?(modules, &(type_tag_count(&1) == 1))
  end

  # The bodies of every `defmodule` in the file, nested ones included.
  defp module_bodies(ast) do
    {_ast, bodies} =
      Macro.prewalk(ast, [], fn
        {:defmodule, _meta, [_name, [do: body]]} = node, bodies -> {node, [body | bodies]}
        node, bodies -> {node, bodies}
      end)

    bodies
  end

  # Counts the type tags declared directly in a module body, not in its nested
  # modules.
  defp type_tag_count(body) do
    body
    |> statements()
    |> Enum.count(&match?({:@, _, [{:moduletag, _, [type]}]} when type in @types, &1))
  end

  defp statements({:__block__, _meta, statements}), do: statements
  defp statements(statement), do: [statement]
end
