#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  import ExUnit.Assertions

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
  )

  @type vec2() :: {integer(), integer()}
  @type id() :: String.t()

  defmodule Model do
    defstruct [:facts, :graph]
  end

  defmodule Fact do
    defstruct [:id, :spec]
  end

  ##

  def main(input_path, target) do
    graph = :digraph.new([:acyclic])
    model = %Model{facts: %{}, graph: graph}

    facts =
      input_path
      |> File.read!()
      |> String.split(["\n", "\r"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
      |> Enum.map(&parse_facts/1)
      |> Enum.sort_by(&{&1.id, &1.spec})
      |> Enum.with_index(fn e, i -> {i + 1, e} end)
      |> Map.new()

    model = index_facts(model, facts)
    Logger.debug("Model: #{inspect model, pretty: true}")

    #ehh = :digraph_utils.topsort(model.graph)
    #Logger.debug("hmm: #{inspect ehh}")
    resolve(model.graph, target)
  end

  ##

  defp parse_facts(line) do
    #Logger.emergency("got line #{inspect line}")
    [id, "is" | tail] = String.split(line)
    spec = parse_spec_tail(tail)
    %Fact{id: id, spec: spec}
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

  ##

  defp index_facts(model, facts) do
    model = Enum.reduce(facts, model, &index_fact(&2, &1)) 
    %{model | facts: Map.new(facts)}
  end

  defp index_fact(model, {fact_nr, %Fact{id: id, spec: spec}}) do
    case spec do
      {:precise, coords} ->
        index_precise(model, fact_nr, id, coords)

      {:relative_to, other_id, offset} ->
        index_relative_to(model, fact_nr, id, other_id, offset)

      {:between, id1, id2} ->
        index_between(model, fact_nr, id, id1, id2)
    end
  end

  #

  defp index_precise(model, _fact_nr, id, coords) do
    model
    |> link_to_coords(id, coords)

    model
  end

  defp link_to_coords(%Model{graph: g} = model, id, coords) do
    coords_vertex = :digraph.add_vertex(g, {:coords, coords})
    id_vertex = :digraph.add_vertex(g, {:id, id})
    :digraph.add_edge(g, id_vertex, coords_vertex, :coords)
    model
  end

  #

  defp index_relative_to(%Model{graph: g} = model, _fact_nr, id, other_id, offset) do
    id_vertex = :digraph.add_vertex(g, {:id, id})
    other_id_vertex = :digraph.add_vertex(g, {:id, other_id})
    :digraph.add_edge(g, other_id_vertex, id_vertex, {:relative_to, other_id, offset})
    model
  end

  #

  defp index_between(%Model{graph: g} = model, _fact_nr, id, id1, id2) do
    id_vertex = :digraph.add_vertex(g, {:id, id})
    :digraph.add_edge(g, id, id1, {:between, id, id1, id2})
    :digraph.add_edge(g, id, id2, {:between, id, id1, id2})
    model
  end

  ##

  defp resolve(g, vertex_id, path \\ []) do
    neighbours = 
      g
      |> neighbours(vertex)
      |> Enum.filter(fn {neigh_id, _label} -> neigh_id not in path end)

    path = [vertex_id | path]

    case Enum.find_value(neighbours, &resolve_neighbour(g, vertex, &1, path)) do
      :todo ->
        :todo
    end
  end

  defp neighbours(g, vertex_id) do
    g
    |> :digraph.edges(vertex_id)
    |> Enum.map(&:digraph.edge(g, &1))
    |> Enum.map(
      fn {_edge, v1, v2, label} ->
        if v1 == vertex_id do
          assert v2 != vertex_id
          {v2, label}
        else
          assert v2 == vertex_id
          {v1, label}
        end
      end)
  end

  defp resolve_neighbour(g, {:id, id}, {{:coords, coords}, :coords}, path) do
    {:coords, coords}
  end

  defp resolve_neighbour(g, {:id, id}, {{:id, neigh_id}, {:relative_to, other_id, offset}}, path) do
    if neigh_id === other_id do
      case resolve(g, {:id, neigh_id}, path) do
        {:coords, other_coords} ->
          add(other_coords, offset)

        nil ->
          nil
      end
    else
      case resolve(g, {:id, 
    end
  end
    

  ##

  #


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
