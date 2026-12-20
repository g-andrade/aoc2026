#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  import ExUnit.Assertions

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
    #| {:halfway_aligned_with, id(), id()}
    #| {:triangulation_candidate, id(), id()}
  )

  @type vec2() :: {number(), number()}
  @type id() :: String.t()

  defmodule State do
    defstruct [:map, :aliases]
  end

  defmodule Cell do
    defstruct [:canon_id, :location, :facts]
  end


  ##

  def main(input_path, target) do
    facts =
      input_path
      |> File.read!()
      |> String.split(["\n", "\r"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
      |> Enum.flat_map(&parse_facts/1)

    state = %State{map: %{}}
    run(state, facts)
  end

  defp expand_aliases(dupsets, target) do
    case Enum.find(dupsets, &MapSet.member?(&1, target)) do
      nil ->
        [target]

      set ->
        set
    end
  end

  ##

  defp parse_facts(line) do
    #Logger.emergency("got line #{inspect line}")
    [id, "is" | tail] = String.split(line)

    case tail do
      ["at", vec2_str] ->
        [{id, {:precise, parse_vec2(vec2_str)}}]

      [vec2_str, "from", other_id] ->
        offset = parse_vec2(vec2_str)
        [
          {id, {:relative_to, other_id, offset}},
          {other_id, {:relative_to, id, multiply(offset, -1)}}
        ]

      ["between", id1, "and", id2] ->
        [
          {:between, id1, id2},
          {:between, id2, id1}
        ]
    end
  end

  defp parse_vec2(str) do
    {x, "," <> y_str} = Integer.parse(str)
    {y, ""} = Integer.parse(y_str)
    {x, y}
  end

  ##

  def run(state, [fact | next]) do
    state
    |> add_fact(fact)
    |> run(state, next)
  end

  def run(state, []) do
    state
  end

  ##

  def add_fact(state, {id, fact}) do
    cell = %Cell{} = get_cell(state, id)
    cell = %{cell | facts: [fact | cell.facts]}
    cell = handle_cell_fact(state, cell, fact)
  end

  defp handle_cell_fact(state, %Cell{location: location}, fact) do
    fact_location = fact_location(fact)

    if location_score(fact_location) > location_score(location) do
      %{cell | location: fact_location}
    end
  end

  defp fact_location({:precise, coords}), do: {:precise, coords}

  defp fact_location({:relative_to, other_id, 

  ##

  defp add({x, y}, {offset_x, offset_y}) do
    {x + offset_x, y + offset_y}
  end

  def diff({x1, y1}, {x2, y2}) do
    {x1 - x2, y1 - y2}
  end

  def multiply({x, y}, v) do
    {x * v, y * v}
  end

  defp halfway({x1, y1} = coords1, {x2, y2}) do
    offset_x = div(x2 - x1, 2)
    offset_y = div(y2 - y1, 2)
    add(coords1, {offset_x, offset_y})
  end
end

[input_path, target] = System.argv()
Day07.main(input_path, target)
