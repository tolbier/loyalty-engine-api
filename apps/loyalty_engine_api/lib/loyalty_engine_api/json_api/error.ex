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
          optional(:source) => %{pointer: String.t()} | %{header: String.t()}
        }

  @typedoc """
  Optional `detail` of an error, and its source: a `pointer` to the request
  document, or the name of a request `header`.
  """
  @type option :: {:detail, String.t()} | {:pointer, String.t()} | {:header, String.t()}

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
    |> put_header(opts[:header])
  end

  @doc """
  Builds the `422` error of an invalid attribute of the request document, with
  its stable code and a pointer to `/data/attributes/<attribute>`.
  """
  @spec invalid_attribute(String.t(), atom() | String.t(), String.t()) :: t()
  def invalid_attribute(attribute, code, detail) do
    new(422,
      code: to_string(code),
      title: "Invalid attribute",
      detail: detail,
      pointer: "/data/attributes/#{attribute}"
    )
  end

  defp put_detail(error, nil), do: error
  defp put_detail(error, detail), do: Map.put(error, :detail, detail)

  defp put_pointer(error, nil), do: error
  defp put_pointer(error, pointer), do: Map.put(error, :source, %{pointer: pointer})

  defp put_header(error, nil), do: error
  defp put_header(error, header), do: Map.put(error, :source, %{header: header})
end
