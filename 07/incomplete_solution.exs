#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
    | {:halfway_aligned_with, id(), id()}
  )

  @type vec2() :: {number(), number()}
  @type id() :: String.t()

  ##

  def main(input_path, target) do
    {fact_list, all_aliases} =
      input_path
      |> File.read!()
      |> String.split(["\n", "\r"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
      |> Enum.flat_map(&parse_facts/1)
      |> deduplicate_all()

    fact_list = Enum.filter(fact_list, &(not spec_pair_halfway?(&1)))

    facts =
      fact_list
      |> Enum.group_by(&elem(&1, 0))
      |> Map.new(fn {id, prefixed_facts} -> 
        {id, prefixed_facts |> Enum.map(&elem(&1, 1)) |> Enum.uniq()} 
      end)

    total_facts = facts |> Map.values() |> List.flatten() |> length()
    Logger.info("Parsed #{total_facts} facts: #{inspect(facts, pretty: true)}")

    target = deduplicate_id(target, all_aliases)
    coords = resolve(facts, [target])
    Logger.info("Coords of #{inspect target}: #{inspect coords}")
  end

  ##

  defp parse_facts(line) do
    #Logger.emergency("got line #{inspect line}")
    [id, "is" | tail] = String.split(line)
    spec = parse_spec_tail(tail)
    extended_spec_pairs = extend_spec(id, spec)
    [{id, spec} | extended_spec_pairs]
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

  defp extend_spec(id, spec) do
    case spec do
      {:precise, _} ->
        []

      {:relative_to, other_id, offset} ->
        [{other_id, {:relative_to, id, minus_one(offset)}}]

      {:between, id1, id2} ->
        [
          {id1, {:halfway_aligned_with, id, id2}},
          {id2, {:halfway_aligned_with, id, id1}}
        ]
    end
  end

  defp minus_one({x, y}) do
    {-x, -y}
  end

  ##

  defp deduplicate_all(facts, iterations \\ 1, all_aliases \\ []) do
    groups = List.flatten([
      deduplication_groups(facts)
    ])

    unless groups == [] do
      all_aliases = merge_deduplication_groups(groups ++ all_aliases)
      facts = 
        facts 
        |> Enum.map(&deduplicate_fact(&1, all_aliases)) 
        |> Enum.uniq()
      deduplicate_all(facts, iterations + 1, all_aliases)
    else
      Logger.notice("Deduplication: finished after #{iterations} iteration(s)")
      {facts, all_aliases}
    end
  end

  defp deduplication_groups(facts) do
      facts
      #|> Enum.filter(&fact_pair_offset?/1)
      |> Enum.group_by(&pair_deduplication_group/1)
      |> Enum.filter(fn {_, pairs} -> length(pairs) > 1 end)
      |> Enum.map(fn {_fact, pairs} -> 
        alias_list = pairs |> Enum.map(&(elem(&1, 0))) |> :lists.usort()
        [canon_id | _] = alias_list
        set = MapSet.new(alias_list)
        {canon_id, set}
      end)
  end

  defp pair_deduplication_group({_id, spec}) do
    case spec do
      {:precise, _} ->
        spec

      {:relative_to, _, _} ->
        spec

      {:between, id1, id2} ->
        spec
      #{:between, min(id1, id2), max(id1, id2)}

      {:halfway_aligned_with, _, _} ->
        spec
    end
  end

  # defp fact_pair_offset?({_id, fact}) do
  #   case fact do
  #     {:relative_to, _, _} ->
  #       true

  #     _ ->
  #       false
  #   end
  # end

  defp merge_deduplication_groups(list, acc \\ [])

  defp merge_deduplication_groups([{canon_id, set} | next], acc) do
    case Enum.split_with(next, fn {_, set2} -> not MapSet.disjoint?(set, set2) end) do
      {[], _} ->
        acc = [{canon_id, set} | acc]
        merge_deduplication_groups(next, acc)

      {intersecting, non_intersecting} ->
        Logger.debug("intersection! #{inspect {canon_id, set}}, #{inspect intersecting}")
        canon_ids = [canon_id | Enum.map(intersecting, &elem(&1, 0))]
        new_canon_id = Enum.min(canon_ids)

        intersecting_sets = Enum.map(intersecting, &elem(&1, 1))
        merged_set = Enum.reduce(intersecting_sets, set, &MapSet.union/2)
        Logger.debug("Merged set: #{inspect merged_set}")

        acc = [{new_canon_id, merged_set} | acc]
        merge_deduplication_groups(non_intersecting, acc)
    end
  end

  defp merge_deduplication_groups([], acc) do
    acc
  end

  defp deduplicate_fact({id, fact}, groups) do
    deduplicated_id = deduplicate_id(id, groups)

    case fact do
      {:precise, _} ->
        {deduplicated_id, fact}

      {:relative_to, other_id, offset} ->
        {deduplicated_id, {:relative_to, deduplicate_id(other_id, groups), offset}}

      {:between, id1, id2} ->
        deduplicated_id1 = deduplicate_id(id1, groups)
        deduplicated_id2 = deduplicate_id(id2, groups)
        {deduplicated_id, {:between, 
          min(deduplicated_id1, deduplicated_id2), 
          max(deduplicated_id1, deduplicated_id2)
        }}

      {:halfway_aligned_with, id1, id2} ->
        {deduplicated_id, {:halfway_aligned_with, deduplicate_id(id1, groups), deduplicate_id(id2, groups)}}
    end
  end

  defp deduplicate_id(id, groups) do
    case Enum.find_value(groups, fn {canon_id, set} -> MapSet.member?(set, id) and canon_id end) do
      nil ->
        id

      canon_id ->
        canon_id
    end
  end

  defp spec_pair_halfway?({_id, spec}) do
    case spec do
      {:halfway_aligned_with, _, _} ->
        true

      _ ->
        false
    end
  end

  ##

  defp resolve(facts, [target | prev_path] = path) do
    if Enum.member?(prev_path, target) do
      #Logger.notice("skipping path #{inspect path}")
      nil
    else
      Logger.debug("visiting path #{inspect path}")
      target_facts = Map.get(facts, target, [])
      Enum.find_value(target_facts, &resolve_fact(facts, &1, path))
    end
  end

  defp resolve_fact(facts, fact, path) do
    case fact do
      {:precise, coords} ->
        coords

      {:relative_to, other_id, offset} ->
        case resolve(facts, [other_id | path]) do
          {_, _} = other_coords ->
            Logger.debug("other_coords: #{inspect other_coords}")
            apply_offset(other_coords, offset)

          _ ->
            nil
        end

      {:between, id1, id2} ->
        with {_, _} = coords1 <- resolve(facts, [id1 | path]),
             {_, _} = coords2 <- resolve(facts, [id2 | path])
        do
          halfway(coords1, coords2)
        else
          _ ->
            nil
        end

        #{:halfway_aligned_with, _, _} ->
        #  # resolved elsewhere, used only during deduplication
        #  nil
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
