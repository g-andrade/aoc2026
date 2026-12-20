#!/usr/bin/env elixir

defmodule Day07 do
  require Logger

  import ExUnit.Assertions

  @type spec :: (
    {:precise, vec2()}
    | {:relative_to, id(), vec2()}
    | {:between, id(), id()}
    | {:halfway_aligned_with, id(), id()}
    #| {:triangulation_candidate, id(), id()}
  )

  @type vec2() :: {number(), number()}
  @type id() :: String.t()

  defmodule Model do
    defstruct [:matrix, :alias2pos, :aliases, :unresolved]
  end

  defmodule Cell do
    defstruct [:aliases]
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

    {deduplicated_facts, all_aliases} = deduplicate_all(facts)

    #model_facts = triangulation_specs(deduplicated_facts) ++ deduplicated_facts
    model_facts = deduplicated_facts

    model_facts = Enum.filter(model_facts, &(not spec_pair_halfway?(&1)))
    model = %Model{
      matrix: %{}, 
      alias2pos: %{}, 
      aliases: aliases(all_aliases),
      unresolved: sort_unresolved(model_facts)
    }
    model = resolve_model(model, 1)

    targets = Map.get(model.aliases, target, [target])

    case Enum.find_value(targets, &Map.get(model.alias2pos, &1)) do
      nil ->
        pos = Enum.find_value(targets, &search_through_unknown(model, &1))
        Logger.notice("Position of #{inspect targets}: #{inspect pos}")
          
      pos ->
        Logger.notice("Position of #{inspect targets}: #{inspect pos}")
    end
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

  defp aliases(all_aliases) do
    all_aliases
    |> Enum.flat_map(
      fn {canon_id, set} ->
        list = MapSet.to_list(set)
        Enum.map(set, &{&1, list})
      end)
    |> Map.new()
  end

  ##

  defp triangulation_specs(facts) do
    facts
    |> Enum.filter(&spec_pair_between?/1)
    |> Enum.flat_map(
      fn {id, {:between, id1, id2}} ->
        [
          {id1, {id, id2}},
          {id2, {id, id1}}
        ]
      end)
    |> Enum.group_by(&(elem(&1, 0)))
    |> Enum.map(fn {id, keyed_routes} -> {id, Enum.map(keyed_routes, &(elem(&1, 1)))} end)
    |> Enum.map(&triangulation_candidate/1)
  end

  defp spec_pair_between?({_id, spec}) do
    case spec do
      {:between, _, _} ->
        true

      _ ->
        false
    end
  end

  defp triangulation_candidate({id, pairs}) do
    sorted_pairs = :lists.usort(pairs)
    {id, {:triangulation_candidate, sorted_pairs}}
  end

  ##

  defp resolve_model(%Model{matrix: matrix, alias2pos: alias2pos, unresolved: facts} = model, iterations) do
    case resolve_recur(model, facts, 0, []) do
      {model, 0} ->
        IO.puts(print_unresolved(model.unresolved, model.alias2pos))

        Logger.notice(
          """
          resolve_model finished after #{iterations} iterations.
          * defined #{map_size(matrix)} cells in matrix
          * mapped #{map_size(alias2pos)} IDs to positions
          * #{length(model.unresolved)} left unresolved
          """)

        model

      {model, _} ->
        resolve_model(model, iterations + 1)
    end
  end

  defp resolve_recur(%Model{} = model, [{id, fact} | next], resolved_count, unresolved) do
    case resolve_fact(model, id, fact) do
      {:yes, model} ->
        resolve_recur(model, next, resolved_count + 1, unresolved)

      :no ->
        resolve_recur(model, next, resolved_count, [{id, fact} | unresolved])
    end
  end
 
  defp resolve_recur(%Model{} = model, [], resolved_count, unresolved) do
    {%{model | unresolved: sort_unresolved(unresolved)}, resolved_count}
  end

  ##

  defp print_unresolved([{id, spec} | next], alias2pos) do
    spec_str =
      case spec do
        {:relative_to, other_id, coords} ->
          [
            "relative to #{other_id}",
            if Map.has_key?(alias2pos, other_id) do
              " (KNOWN!!)"
            else
              ""
            end
          ]

        {:between, id1, id2} ->
          [
            "between #{id1}",
            if Map.has_key?(alias2pos, id1) do
              " (KNOWN!!) and "
            else
              " and "
            end,
            id2,
            if Map.has_key?(alias2pos, id2) do
              " (KNOWN!!)"
            else
              ""
            end
          ]

        {:triangulation_candidate, _} ->
          ""
      end

    ["* #{id} #{spec_str}\n" | print_unresolved(next, alias2pos)]
  end

  defp print_unresolved([], _) do
    []
  end

  ##

  defp resolve_fact(%Model{matrix: matrix, alias2pos: alias2pos} = model, id, {:precise, coords}) do
    assert Map.get(alias2pos, id) in [nil, coords]

    case Map.get(matrix, coords) do
      %Cell{} = cell ->
        cell = %{cell | aliases: MapSet.put(cell.aliases, id)}
        matrix = %{matrix | coords => cell}
        model = fill_aliases_2_pos(model, id, coords)
        {:yes, %{model | matrix: matrix}}

      nil ->
        cell = %Cell{aliases: MapSet.new([id])}
        matrix = Map.put(matrix, coords, cell)
        model = fill_aliases_2_pos(model, id, coords)
        {:yes, %{model | matrix: matrix}}
    end
  end

  #defp resolve_fact(%Model{} = model, id, _spec) when is_map_key(model.alias2pos, id) do
  #  {:yes, model}
  #end

  defp resolve_fact(%Model{} = model, id, {:relative_to, other_id, offset} = spec) do
    case resolve_id(model, other_id) do
      nil ->
        case resolve_id(model, id) do
          nil ->
            :no

          coords ->
            other_coords = apply_offset(coords, minus_one(offset))
            resolve_fact(model, other_id, {:precise, other_coords})
        end

      other_coords ->
        coords = apply_offset(other_coords, offset)
        resolve_fact(model, id, {:precise, coords})
    end
  end

  defp resolve_fact(%Model{} = model, id, {:between, id1, id2} = spec) do
    case {resolve_id(model, id1), resolve_id(model, id2)} do
      {nil, nil} ->
        :no

      {nil, coords2} ->
        case resolve_id(model, id) do
          nil ->
            :no

          coords ->
            diff = diff(coords2, coords)
            coords1 = apply_offset(coords2, double(diff))
            resolve_fact(model, id1, {:precise, coords1})
        end

      {coords1, nil} ->
        case resolve_id(model, id) do
          nil ->
            :no

          coords ->
            diff = diff(coords1, coords)
            coords2 = apply_offset(coords1, double(diff))
            resolve_fact(model, id2, {:precise, coords2})
        end


      {coords1, coords2} ->
        coords = halfway(coords1, coords2)
        resolve_fact(model, id, {:precise, coords})
    end
  end

  # defp resolve_fact(%Model{} = model, id, {:triangulation_candidate, sorted_pairs}) do
  #   all_candidates = :lists.filtermap(&resolve_triangulation_candidate_point(model, &1), sorted_pairs)
  #   candidates_unique_by_pos = Enum.uniq_by(all_candidates, &elem(&1, 1))

  #   case candidates_unique_by_pos do
  #     [{id1, coords1}, {id2, coords2}, {id3, coords3} | _] ->
  #       Logger.notice("ehhh? #{inspect id}, #{inspect candidates_unique_by_pos, pretty: true}")
  #       #coords = triangulate_coordinates(coords1, coords2, coords3)
  #       #resolve_fact(model, id, {:precise, coords})
  #       :no

  #     _ ->
  #       Logger.notice(":( #{inspect id}, #{inspect candidates_unique_by_pos, pretty: true}\n#{inspect sorted_pairs}")
  #       :no
  #   end
  # end

  ##

  # defp resolve_triangulation_candidate_point(model, {_through_id, other_id}) do
  #   case resolve_id(model, other_id) do
  #     nil ->
  #       false

  #     coords ->
  #       {true, {other_id, coords}}
  #   end
  # end


  ##

  defp fill_aliases_2_pos(%Model{aliases: all_aliases, alias2pos: alias2pos} = model, id, coords) do
    aliases = Map.get(all_aliases, id, [id])


    alias2pos =
      Enum.reduce(
        aliases,
        alias2pos,
        fn alias, acc ->
          unless Map.has_key?(alias2pos, alias) do
            #Logger.notice("Pointing #{alias} to #{inspect coords}")
            Map.put(acc, alias, coords)
          else
            acc
          end
      end)

    %{model | alias2pos: alias2pos}
  end

  defp sort_unresolved(unresolved) do
    Enum.sort_by(
      unresolved, 
      fn {_, spec} = pair ->
        case spec do
          {:precise, _} ->
            [1, pair]

          _ ->
            [2, pair]
        end
      end
    )
  end

  #

  defp resolve_id(%Model{aliases: aliases, alias2pos: alias2pos}, id) do
    case Map.get(aliases, id) do
      nil ->
        Map.get(alias2pos, id)

      list ->
        Enum.find_value(list, &Map.get(alias2pos, &1))
    end
  end

  ##

  defp map_unresolved([{id, first_spec} | next]) do
    case first_spec do
      {:relative_to, other_id, offset} ->
        map = %{id => {0, 0}, other_id => multiply(offset, -1)}
        map_unresolved_recur(map, next)

      {:between, id1, id2} ->
        map = %{id => {0, 0}}
        map_unresolved_recur(map, next)
    end
  end

  defp map_unresolved(map, [{id, spec} | next]) do
    case spec do
      {:relative_to, 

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

[input_path, target] = System.argv()
Day07.main(input_path, target)
