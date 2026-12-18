#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
  )

  @type vec2() :: {number(), number()}
  @type id() :: String.t()

  ##

  def main(input_path, target) do
    specs =
      input_path
      |> File.read!()
      |> String.split(["\n", "\r"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
      |> Map.new(&parse_spec/1)

    Logger.info("Parsed specs: #{inspect(specs, pretty: true)}")

    coords = resolve(specs, target)
    Logger.info("Coords of #{inspect target}: #{inspect coords}")
  end

  ##

  defp parse_spec(line) do
    #Logger.emergency("got line #{inspect line}")
    [id, "is" | tail] = String.split(line)
    spec = parse_spec_tail(tail)
    {id, spec}
  end

  defp parse_spec_tail(tail) do
    case tail do
      ["at", vec2_str] ->
        {:precise, parse_vec2(vec2_str)}

      [vec2_str, "from", id] ->
        {:relative_to, id, parse_vec2(vec2_str)}

      ["between", id1, "and", id2] ->
        {:between, id1, id2}
    end
  end

  defp parse_vec2(str) do
    {x, "," <> y_str} = Integer.parse(str)
    {y, ""} = Integer.parse(y_str)
    {x, y}
  end

  ##

  defp resolve(specs, target) do
    case Map.fetch!(specs, target) do
      {:precise, coords} ->
        coords

      {:relative_to, other_id, offset} ->
        other_coords = resolve(specs, other_id)
        apply_offset(other_coords, offset)

      {:between, id1, id2} ->
        coords1 = resolve(specs, id1)
        coords2 = resolve(specs, id2)
        halfway(coords1, coords2)
    end
  end

  defp apply_offset({x, y}, {offset_x, offset_y}) do
    {x + offset_x, y + offset_y}
  end

  defp halfway({x1, y1} = coords1, {x2, y2}) do
    offset_x = div(x2 - x1, 2)
    offset_y = div(y2 - y1, 2)
    apply_offset(coords1, {offset_x, offset_y})
  end
end

[input_path, target] = System.argv()
Day07.main(input_path, target)
