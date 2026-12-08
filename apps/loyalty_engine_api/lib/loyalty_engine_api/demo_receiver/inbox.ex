defmodule LoyaltyEngineApi.DemoReceiver.Inbox do
  @moduledoc """
  The demo receiver's memory (step 8.5): the last deliveries each partner
  received, newest first, and how many times each event arrived while a
  failure was chosen with `times`, so it can stop after that many tries;
  ordinary deliveries are not counted, which keeps it bounded (step 8.10).
  It lives in this process only and is lost when the server restarts.
  """

  use GenServer

  alias LoyaltyEngineApi.JsonApi.ResourceId

  @keep 50

  @typedoc "A delivery as the receiver saw it."
  @type delivery :: %{
          id: ResourceId.t(),
          webhook_id: String.t() | nil,
          event_type: String.t() | nil,
          verified: boolean(),
          answered_with: pos_integer(),
          received_at: DateTime.t(),
          payload: term()
        }

  @doc "Starts the inbox, registered under its module's name."
  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts),
    do: GenServer.start_link(__MODULE__, :ok, Keyword.put_new(opts, :name, __MODULE__))

  @doc "Counts one more arrival of the partner's event and returns how many there were."
  @spec arrive(ResourceId.t(), String.t()) :: pos_integer()
  def arrive(partner_id, webhook_id),
    do: GenServer.call(__MODULE__, {:arrive, partner_id, webhook_id})

  @doc "Keeps a delivery of the partner, dropping the oldest past #{@keep}."
  @spec record(ResourceId.t(), delivery()) :: :ok
  def record(partner_id, delivery),
    do: GenServer.call(__MODULE__, {:record, partner_id, delivery})

  @doc "The partner's deliveries, newest first."
  @spec list(ResourceId.t()) :: [delivery()]
  def list(partner_id), do: GenServer.call(__MODULE__, {:list, partner_id})

  @impl true
  @spec init(:ok) :: {:ok, map()}
  def init(:ok), do: {:ok, %{deliveries: %{}, arrivals: %{}}}

  @impl true
  @spec handle_call(term(), GenServer.from(), map()) :: {:reply, term(), map()}
  def handle_call({:arrive, partner_id, webhook_id}, _from, state) do
    key = {partner_id, webhook_id}
    count = Map.get(state.arrivals, key, 0) + 1
    {:reply, count, put_in(state.arrivals[key], count)}
  end

  def handle_call({:record, partner_id, delivery}, _from, state) do
    deliveries = Enum.take([delivery | Map.get(state.deliveries, partner_id, [])], @keep)
    {:reply, :ok, put_in(state.deliveries[partner_id], deliveries)}
  end

  def handle_call({:list, partner_id}, _from, state),
    do: {:reply, Map.get(state.deliveries, partner_id, []), state}
end
