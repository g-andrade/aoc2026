#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  import ExUnit.Assertions

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
  )

  @type vec2() :: {number(), number()}
  @type id() :: String.t()

  defmodule Model do
    defstruct [:graph]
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
      |> Enum.sort()


    graph = Graph.new(type: :undirected)
    graph = Enum.reduce(facts, graph, &add_fact(&2, &1))
    Logger.notice("graph: #{inspect graph}")

    precise_ids = for {id, {:precise, _}} <- facts, do: id
    
    Enum.each(
      precise_ids,
      fn id ->
        path = Graph.get_shortest_path(graph, id, target)
        Logger.notice("shortest path from #{inspect id}: #{inspect path}")
      end)
  end

  ##

  defp parse_facts(line) do
    #Logger.emergency("got line #{inspect line}")
    [id, "is" | tail] = String.split(line)
    spec = parse_spec_tail(tail)
    [{id, spec}]
  end

  defp parse_spec_tail(tail) do
    case tail do
      ["at", vec2_str] ->
        {:precise, parse_vec2(vec2_str)}

      [vec2_str, "from", id] ->
        {:relative_to, id, parse_vec2(vec2_str)}

      ["between", id1, "and", id2] ->
        {:between, min(id1, id2), max(id1, id2)}
    end
  end

  defp parse_vec2(str) do
    {x, "," <> y_str} = Integer.parse(str)
    {y, ""} = Integer.parse(y_str)
    {x, y}
  end

  defp minus_one({x, y}) do
    {-x, -y}
  end

  ##

  defp add_fact(graph, {id, spec}) do
    case spec do
      {:precise, coords} ->
        Graph.add_vertex(graph, id, [coords: coords])

      {:relative_to, other_id, offset} ->
        Graph.add_edge(graph, id, other_id, label: {:relative_to, offset})

      {:between, id1, id2} ->
        graph
        |> Graph.add_edge(id1, id2, label: {:between, id1, id2})
        |> Graph.add_edge(id1, id, label: {:half_between, id2})
        |> Graph.add_edge(id2, id, label: {:half_between, id1})
    end
  end

  ##


  defp apply_offset({x, y}, {offset_x, offset_y}) do
    {x + offset_x, y + offset_y}
  end

  def diff({x1, y1}, {x2, y2}) do
    {x1 - x2, y1 - y2}
  end

  def double({x, y}) do
    {x * 2, y * 2}
  end

  defp halfway({x1, y1} = coords1, {x2, y2}) do
    offset_x = div(x2 - x1, 2)
    offset_y = div(y2 - y1, 2)
    apply_offset(coords1, {offset_x, offset_y})
  end
end

##

[input_path, target] = System.argv()

Mix.install([{:libgraph, "~> 0.17"}])

Day07.main(input_path, target)
