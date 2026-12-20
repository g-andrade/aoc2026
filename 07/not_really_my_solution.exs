#!/usr/bin/env elixir

Code.require_file("gauss.ex", __DIR__)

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

    all_ids = collect_identifiers(facts)
    indices = all_ids |> Enum.with_index() |> Map.new()

    nr_of_rows = length(facts)
    row_length = map_size(indices) + 1

    empty_row = :array.new(row_length, {:default, 0})
    empty_matrix = :array.new(nr_of_rows, {:default, empty_row})

    {x_matrix, y_matrix} = fill_matrix(facts, indices, empty_matrix)

    x_result = Gauss.solve(x_matrix)
    y_result = Gauss.solve(y_matrix)

    target_index = Enum.find_index(all_ids, &(&1 == target))
    target_x = Map.fetch!(x_result, target_index)
    target_y = Map.fetch!(y_result, target_index)

    Logger.notice("result: #{inspect {target_x, target_y}}")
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

  defp collect_identifiers(facts) do
    facts
    |> Enum.flat_map(&fact_identifiers/1)
    |> :lists.usort()
  end

  defp fact_identifiers({id, spec}) do
    [id | spec_identifiers(spec)]
  end

  defp spec_identifiers(spec) do
    case spec do
      {:precise, _} ->
        []

      {:relative_to, other_id, _} ->
        [other_id]

      {:between, id1, id2} ->
        [id1, id2]
    end
  end

  ##

  defp fill_matrix(facts, indices, empty_matrix) do
    facts
    |> Enum.with_index()
    |> Enum.reduce({empty_matrix, empty_matrix}, &fact_rows(&1, indices, &2))
  end

  defp fact_rows({{id, spec}, i}, indices, {x_matrix, y_matrix}) do
    index = Map.fetch!(indices, id)

    case spec do
      {:precise, {x, y}} ->
        {fill_precise_row(index, x, x_matrix, i), fill_precise_row(index, y, y_matrix, i)}

      {:relative_to, other_id, {offset_x, offset_y}} ->
        other_index = Map.fetch!(indices, other_id)
        {
          fill_relative_row(index, other_index, offset_x, x_matrix, i), 
          fill_relative_row(index, other_index, offset_y, y_matrix, i)
        }

      {:between, id1, id2} ->
        index1 = Map.fetch!(indices, id1)
        index2 = Map.fetch!(indices, id2)
        {
          fill_between_row(index, index1, index2, x_matrix, i),
          fill_between_row(index, index1, index2, y_matrix, i)
        }
    end

  end

  defp fill_precise_row(index, coord_value, matrix, i) do
    matrix
    |> matrix_set(i, index, 1)
    |> matrix_set(i, :last, coord_value)
  end

  defp fill_relative_row(index, other_index, offset_value, matrix, i) do
    matrix
    |> matrix_set(i, index, 1)
    |> matrix_set(i, other_index, -1)
    |> matrix_set(i, :last, offset_value)
  end

  defp fill_between_row(index, index1, index2, matrix, i) do
    matrix
    |> matrix_set(i, index, 2)
    |> matrix_set(i, index1, -1)
    |> matrix_set(i, index2, -1)
  end

  ##

  defp matrix_set(matrix, i, j, value) do
    row = :array.get(i, matrix)
    j = if j == :last, do: :array.size(row) - 1, else: j
    row = :array.set(j, value, row)
    :array.set(i, row, matrix)
  end

  ##

  defp vec2_add({x, y}, {offset_x, offset_y}) do
    {x + offset_x, y + offset_y}
  end

  def vec2_diff({x1, y1}, {x2, y2}) do
    {x1 - x2, y1 - y2}
  end

  defp vec2_halfway({x1, y1} = coords1, {x2, y2}) do
    offset_x = div(x2 - x1, 2)
    offset_y = div(y2 - y1, 2)
    vec2_add(coords1, {offset_x, offset_y})
  end
end

##

[input_path, target] = System.argv()
Day07.main(input_path, target)
