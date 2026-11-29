defmodule LoyaltyEngineApi.JsonApi.Error do
  @moduledoc """
  Builds JSON:API error objects (D17). The `code` is stable; the `title` and
  `detail` are English text for developers.
  """

  alias Plug.Conn.Status

  @type t :: %{
          required(:status) => String.t(),
          required(:code) => String.t(),
          required(:title) => String.t(),
          optional(:detail) => String.t(),
          optional(:source) => %{pointer: String.t()}
        }

  @typedoc "Optional `detail` and `pointer` of an error."
  @type option :: {:detail, String.t()} | {:pointer, String.t()}

  @doc """
  Builds an error for a status. The code defaults to the status reason, such as
  `not_found` for `404`, and the title to its reason phrase.
  """
  @spec new(Plug.Conn.status(), [option() | {:code, String.t()} | {:title, String.t()}]) :: t()
  def new(status, opts \\ []) do
    status = Status.code(status)

    %{
      status: Integer.to_string(status),
      code: Keyword.get_lazy(opts, :code, fn -> Atom.to_string(Status.reason_atom(status)) end),
      title: Keyword.get_lazy(opts, :title, fn -> Status.reason_phrase(status) end)
    }
    |> put_detail(opts[:detail])
    |> put_pointer(opts[:pointer])
  end

  defp put_detail(error, nil), do: error
  defp put_detail(error, detail), do: Map.put(error, :detail, detail)

  defp put_pointer(error, nil), do: error
  defp put_pointer(error, pointer), do: Map.put(error, :source, %{pointer: pointer})
end
