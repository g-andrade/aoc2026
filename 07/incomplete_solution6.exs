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

  defmodule Model do
    defstruct [:trigger_counter, :triggers, :resolved, :matrix]
  end

  defmodule Trigger do
    defstruct [:desc, :options, :fun]
  end

  defmodule Cell do
    defstruct [:aliases]
  end

  ##

  def main(input_path, target) do
    {facts, dupsets} =
      input_path
      |> File.read!()
      |> String.split(["\n", "\r"])
      |> Enum.map(&String.trim/1)
      |> Enum.filter(&(&1 != ""))
      |> Enum.flat_map(&parse_facts/1)
      |> deduplicate_facts()

    model = %Model{trigger_counter: 0, triggers: %{}, resolved: %{}, matrix: %{}}
    model = run(model, facts)

    IO.puts("Triggers left:\n#{model.triggers |> Map.values() |> Enum.map(&(&1.desc)) |> Enum.sort() |> Enum.join("\n")}")

    Logger.notice("model has #{map_size(model.triggers)} triggers left; #{map_size(model.resolved)} positions known")

    aliases = expand_aliases(dupsets, target)

    case Enum.find_value(aliases, &Map.get(model.resolved, &1)) do
      nil ->
        Logger.error("Target #{inspect target} unknown (aliases: #{inspect aliases})")

      coords ->
        Logger.notice("Target #{inspect target} has position #{inspect coords}")
    end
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

  ##

  defp deduplicate_facts(facts) do
    deduplicate_facts_recur(facts, [], [])
  end

  defp deduplicate_facts_recur([{id, spec} | next], dupsets, prev) do
    duplicates1 = Enum.map(next, &detect_duplicate(id, spec, &1)) |> Enum.filter(&(&1 != nil))
    duplicates2 = Enum.map(prev, &detect_duplicate(id, spec, &1)) |> Enum.filter(&(&1 != nil))

    case merge_deduplication_lists(duplicates1 ++ duplicates2, []) do
      [] ->
        deduplicate_facts_recur(next, dupsets, [{id, spec} | prev])

      new_dups ->
        dupsets = merge_deduplication_lists(new_dups ++ dupsets, [])
        [{id, spec} | next] = Enum.map([{id, spec} | next], &dedup_spec(&1, dupsets))
        prev = Enum.map(prev, &dedup_spec(&1, dupsets))
        deduplicate_facts_recur(next, dupsets, [{id, spec} | prev])
    end
  end

  defp deduplicate_facts_recur([], dupsets, prev) do
    {Enum.uniq(prev), dupsets}
  end

  defp detect_duplicate(id, {:precise, coords}, {candidate_id, {:precise, candidate_coords}}) do
    if candidate_coords == candidate_coords do
      MapSet.new([id, candidate_id])
    end
  end

  defp detect_duplicate(id, {:relative_to, other_id, offset}, {candidate_id, {:relative_to, candidate_other_id, candidate_offset}}) do
    cond do
      id == candidate_id and offset == candidate_offset ->
        MapSet.new([other_id, candidate_other_id])

      other_id == candidate_other_id and offset == candidate_offset ->
        MapSet.new([id, candidate_id])

      id == candidate_other_id and offset == multiply(candidate_offset, -1) ->
        # A is offset 20,10 from B
        # B is offset -20,-10 from X
        MapSet.new([candidate_id, other_id])

      true ->
        nil
    end
  end

  defp detect_duplicate(id, {:between, id1, id2}, {candidate_id, {:between, candidate_id1, candidate_id2}}) do
    case {id == candidate_id, id1 == candidate_id1, id2 == candidate_id2, id2 == candidate_id1, id1 == candidate_id2} do
      {false, true, true, _, _} ->
        MapSet.new([id, candidate_id])

      {true, false, true, _, _} ->
        MapSet.new([id1, candidate_id1])

      {true, true, false, _, _} ->
        MapSet.new([id2, candidate_id2])

      {true, false, false, true, false} ->
        MapSet.new([id1, candidate_id2])

      {true, false, false, false, true} ->
        MapSet.new([id2, candidate_id1])

      {_, _, _, _, _} ->
        nil
    end
  end

  defp detect_duplicate(_, _, _) do
    nil
  end

  ##

  defp merge_deduplication_lists([set | next], acc) do
    case Enum.split_with(next, &(not MapSet.disjoint?(set, &1))) do
      {[], next} ->
        merge_deduplication_lists(next, [set | acc])

      {overlapping, next} ->
        set = Enum.reduce(overlapping, set, &MapSet.union/2)
        merge_deduplication_lists([set | next], acc)
    end
  end

  defp merge_deduplication_lists([], acc) do
    acc
  end

  ##

  defp dedup_spec({id, {:precise, coords}}, dupsets) do
    {dedup_id(id, dupsets), {:precise, coords}}
  end

  defp dedup_spec({id, {:relative_to, other_id, offset}}, dupsets) do
    {dedup_id(id, dupsets), {:relative_to, dedup_id(other_id, dupsets), offset}}
  end

  defp dedup_spec({id, {:between, id1, id2}}, dupsets) do
    {dedup_id(id, dupsets), {:between, dedup_id(id1, dupsets), dedup_id(id2, dupsets)}}
  end

  defp dedup_id(id, dupsets) do
    case Enum.find(dupsets, &(MapSet.member?(&1, id))) do
      nil ->
        id

      set ->
        Enum.min(set)
    end
  end

  ##

  defp run(model, [{id, spec} | next]) do
    case spec do
      {:precise, coords} ->
        model
        |> add_known(id, coords)
        |> reeval()
        |> run(next)

      {:relative_to, other_id, offset} ->
        model
        |> add_relative_to(id, other_id, offset)
        |> reeval()
        |> run(next)

      {:between, id1, id2} ->
        model
        |> add_between(id, id1, id2)
        |> reeval()
        |> run(next)
    end
  end

  defp run(model, []) do
    run_finish(model)
  end

  defp run_finish(model) do
    count_before = map_size(model.triggers)
    model = reeval(model)
    count_after = map_size(model.triggers)

    if count_after < count_before do
      run_finish(model)
    else
      model
    end
  end

  defp add_known(%Model{} = model, id, coords) do
    if Map.has_key?(model.resolved, id) do
      model
    else
      resolved = Map.put(model.resolved, id, coords)
      model = %{model | resolved: resolved}

      case Map.get(model.matrix, coords) do
        nil ->
          cell = %Cell{aliases: MapSet.new([id])}
          matrix = Map.put(model.matrix, coords, cell)
          %{model | matrix: matrix}

        %Cell{} = cell ->
          cell = %Cell{aliases: MapSet.put(cell.aliases, id)}
          matrix = Map.put(model.matrix, coords, cell)
          %{model | matrix: matrix}
      end
    end
  end

  ##

  defp add_relative_to(model, id, other_id, offset) do
    add_trigger(
      model,
      "#{id} is relative #{inspect offset} to #{other_id}",
      [id, other_id],
      fn model ->
        case {Map.get(model.resolved, id), Map.get(model.resolved, other_id)} do
          {{_, _} = coords, nil} ->
            other_coords = add(coords, multiply(offset, -1))
            {other_id, other_coords}

          {nil, {_, _} = other_coords} ->
            coords = add(other_coords, offset)
            {id, coords}

          {{_, _}, {_, _}} ->
            :handled
        end
      end)
  end

  ##

  defp add_between(model, id, id1, id2) do
    add_trigger(
      model,
      "#{id} is between #{id1} and #{id2}",
      [[id, id1], [id, id2], [id1, id2]],
      fn model ->
        case {Map.get(model.resolved, id), Map.get(model.resolved, id1), Map.get(model.resolved, id2)} do
          {{_, _} = coords, {_, _} = coords1, nil} ->
            one_to_middle = diff(coords, coords1)
            coords2 = add(coords, one_to_middle)
            {id2, coords2}

          {{_, _} = coords, nil, {_, _} = coords2} ->
            two_to_middle = diff(coords, coords2)
            coords1 = add(coords, two_to_middle)
            {id1, coords1}

          {nil, {_, _} = coords1, {_, _} = coords2} ->
            coords = halfway(coords1, coords2)
            {id, coords}

          {{_, _}, {_, _}, {_, _}} ->
            :handled
        end
      end)
  end


  ##

  defp add_trigger(model, desc, options, fun) do
    trigger_id = model.trigger_counter + 1
    assert Map.get(model.triggers, trigger_id) === nil

    trigger = %Trigger{desc: desc, options: options, fun: fun}
    triggers = Map.put(model.triggers, trigger_id, trigger)
    %{model | trigger_counter: trigger_id, triggers: triggers}
  end

  ##

  defp reeval(model) do
    iter = :maps.iterator(model.triggers)
    reeval_recur(model, :maps.next(iter))
  end

  defp reeval_recur(model, {trigger_id, %Trigger{options: options} = trigger, iter}) do
    if Enum.find(options, &trigger_all_known?(model, &1)) do
      fun = trigger.fun
      triggers = Map.delete(model.triggers, trigger_id)
      %{model | triggers: triggers}

      case fun.(model) do
        {revealed_id, coords} ->
          model = add_known(model, revealed_id, coords)
          reeval_recur(model, :maps.next(iter))

        :handled ->
          reeval_recur(model, :maps.next(iter))      
      end
    else
      reeval_recur(model, :maps.next(iter))      
    end
  end

  defp reeval_recur(model, :none) do
    model
  end

  defp trigger_all_known?(model, <<id::bytes>>) do
    Map.has_key?(model.resolved, id)
  end

  defp trigger_all_known?(model, list) do
    Enum.all?(list, &Map.has_key?(model.resolved, &1))
  end

  ##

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
