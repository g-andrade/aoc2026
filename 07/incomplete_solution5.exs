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
    defstruct [:groups, :resolved_count, :unresolved]
  end

  defmodule Group do
    defstruct [:origin, :matrix, :alias2pos]
  end

  defmodule Cell do
    defstruct [:coords, :aliases]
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

    model = %Model{groups: %{}, resolved_count: 0, unresolved: []}
    model = assign_facts(model, facts)
    
    Logger.notice("Finished with #{inspect map_size(model.groups), pretty: true} group(s), #{length(model.unresolved)} unresolved facts")

    case get_group_for_id(model, target) do
      nil ->
        Logger.error("No group for #{inspect target}")

      %Group{} = group ->
        Logger.notice("Group for #{inspect target} is #{inspect group.origin}")
        
        cell = resolve_id(group, target)
        Logger.notice("Resolved cell: #{inspect cell}")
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

  defp assign_facts(%Model{} = model, [{id, spec} | next]) do
    case assign_fact(model, id, spec) do
      :unresolved ->
        model = %{model | unresolved: [{id, spec} | model.unresolved]}
        assign_facts(model, next)

      %Model{} = model ->
        model = %{model | resolved_count: model.resolved_count + 1}
        assign_facts(model, next)
    end
  end

  defp assign_facts(%Model{} = model, []) do
    if model.resolved_count > 0 and model.unresolved != [] do
      next = model.unresolved
      model = %{model | resolved_count: 0, unresolved: []}
      assign_facts(model, next)
    else
      model
    end
  end

  defp assign_fact(model, id, spec) do
    case spec do
      {:precise, coords} ->
        assign_precise(model, id, coords)

      {:relative_to, other_id, offset} ->
        assign_relative(model, id, other_id, offset)

      {:between, id1, id2} ->
        assign_between(model, id, id1, id2)
    end
  end

  defp assign_precise(%Model{} = model, id, coords) do
    group = %Group{} = get_group(model, :precise)
    group = place_cell(group, id, coords)
    put_group(model, group)
  end

  defp place_cell(%Group{matrix: matrix, alias2pos: alias2pos} = group, id, coords) do
    case Map.get(matrix, coords) do
      %Cell{aliases: aliases} = cell ->
        unless Map.has_key?(aliases, id) do
          assert Map.get(alias2pos, id) === nil
          cell = %{cell | aliases: MapSet.put(aliases, id)}
          matrix = %{matrix | coords => cell}
          alias2pos = Map.put(alias2pos, id, coords)
          %{group | matrix: matrix, alias2pos: alias2pos}
        else
          assert Map.get(alias2pos, id) !== nil
          group
        end

      nil ->
        assert Map.get(alias2pos, id) === nil
        cell = %Cell{coords: coords, aliases: MapSet.new([id])}
        matrix = Map.put(matrix, coords, cell)
        alias2pos = Map.put(alias2pos, id, coords)
        %{group | matrix: matrix, alias2pos: alias2pos}
    end
  end

  ##

  defp assign_relative(%Model{} = model, id, other_id, offset) do
    case get_groups_for_ids(model, [id, other_id]) do
      %Group{} = group ->
        result = place_relative_cell_simple(group, id, other_id, offset)
        put_group(model, result)

      {%Group{} = group1, %Group{} = group2} ->
        result = place_relative_cell_cross(group1, id, group2, other_id, offset)
        put_group(model, result)
    end
  end

  defp place_relative_cell_simple(group, id, other_id, offset) do
    case {resolve_id(group, id), resolve_id(group, other_id)} do
      {:unknown, :unknown} ->
        # First cell in group
        assert map_size(group.matrix) == 0

        group 
        |> place_cell(id, {0, 0})
        |> place_cell(other_id, multiply(offset, -1))

      {:unknown, %Cell{} = other_cell} ->
        group
        |> place_cell(id, add(other_cell.coords, offset))

      {%Cell{} = cell, :unknown} ->
        group
        |> place_cell(other_id, add(cell.coords, multiply(offset, -1)))

      {%Cell{}, %Cell{}} ->
        group
    end
  end

  defp place_relative_cell_cross(group1, id, group2, other_id, offset) do
    cell1 = %Cell{} = resolve_id(group1, id)
    cell2 = %Cell{} = resolve_id(group2, other_id)

    if group_priority(group2) >= group_priority(group1) do
      new_cell1_coords = add(cell2.coords, offset)
      transform_vec = diff(new_cell1_coords, cell1.coords)
      merge_groups(group2, group1, transform_vec)
    else
      new_cell2_coords = add(cell1.coords, multiply(offset, -1))
      transform_vec = diff(new_cell2_coords, cell2.coords)
      merge_groups(group1, group2, transform_vec)
    end
  end

  defp group_priority(%Group{origin: origin}) do
    case origin do
      :precise ->
        200

      {:cell, _} ->
        100
    end
  end


  defp resolve_id(%Group{alias2pos: alias2pos, matrix: matrix}, id) do
    case Map.get(alias2pos, id, :unknown) do
      :unknown ->
        :unknown

      coords ->
        Map.fetch!(matrix, coords)
    end
  end

  ##

  defp merge_groups(%Group{} = group_into, %Group{origin: from_origin} = group_from, transform_vec) do
    assert from_origin !== :precise
    Logger.notice("Merging group #{inspect from_origin} into #{inspect group_into.origin}")

    matrix = Enum.reduce(group_from.matrix, group_into.matrix, &transform_cell(&2, &1, transform_vec))
    alias2pos = Enum.reduce(group_from.alias2pos, group_into.alias2pos, &transform_alias2pos_entry(&2, &1, transform_vec))
    merged_group = %{group_into | matrix: matrix, alias2pos: alias2pos}

    {:merged, merged_group, {:delete, from_origin}}
  end

  defp transform_cell(matrix_into, {coords_before, cell = %Cell{}}, transform_vec) do
    coords_after = add(coords_before, transform_vec)

    case Map.get(matrix_into, coords_after) do
      nil ->
        updated_cell = %{cell | coords: coords_after}
        Map.put(matrix_into, coords_after, updated_cell)

      %Cell{} = existing_cell ->
        aliases = MapSet.union(existing_cell.aliases, cell.aliases)
        updated_cell = %{existing_cell | aliases: aliases}
        %{matrix_into | coords_after => updated_cell}
    end
  end

  defp transform_alias2pos_entry(alias2pos_into, {id, coords_before}, transform_vec) do
    assert Map.get(alias2pos_into, id) === nil
    coords_after = add(coords_before, transform_vec)
    Map.put(alias2pos_into, id, coords_after)
  end

  ##

  defp assign_between(%Model{} = model, id, id1, id2) do
    case get_groups_for_ids(model, [id, id1, id2]) do
      %Group{} = group ->
        result = place_between_simple(group, id, id1, id2)
        put_group(model, result)

      {group, group1, group2} ->
        result = place_between_cross(group, id, group1, id1, group2, id2)
        put_group(model, result)
    end
  end

  defp place_between_simple(%Group{} = group, id, id1, id2) do
    case {resolve_id(group, id), resolve_id(group, id1), resolve_id(group, id2)} do
      {:unknown, :unknown, :unknown} ->
        :unresolved

      {:unknown, :unknown, %Cell{}} ->
        :unresolved

      {:unknown, %Cell{}, :unknown} ->
        :unresolved

      {%Cell{}, :unknown, :unknown} ->
        :unresolved

      {:unknown, %Cell{} = cell1, %Cell{} = cell2} ->
        coords = halfway(cell1.coords, cell2.coords)
        place_cell(group, id, coords)

      {%Cell{} = cell, :unknown, %Cell{} = cell2} ->
        from2_to_middle = diff(cell.coords, cell2.coords)
        coords1 = add(cell.coords, from2_to_middle)
        place_cell(group, id1, coords1)

      {%Cell{} = cell, %Cell{} = cell1, :unknown} ->
        from1_to_middle = diff(cell.coords, cell1.coords)
        coords2 = add(cell.coords, from1_to_middle)
        place_cell(group, id2, coords2)

      {%Cell{}, %Cell{}, %Cell{}} ->
        group
    end
  end

  ##

  defp place_between_cross(nil, _, group1, _, group2, _) when group2.origin != group1.origin do
    :unresolved
  end

  defp place_between_cross(group, _, nil, _, group2, _) when group.origin != group2.origin do
    :unresolved
  end

  defp place_between_cross(group, _, group1, _, nil, _) when group.origin != group1.origin do
    :unresolved
  end

  #

  defp place_between_cross(nil, id, group, id1, _, id2) do
    cell1 = %Cell{} = resolve_id(group, id1)
    cell2 = %Cell{} = resolve_id(group, id2)
    
    new_middle_coords = halfway(cell1.coords, cell2.coords)
    place_cell(group, id, new_middle_coords)
  end

  defp place_between_cross(group, id, nil, id1, _, id2) do
    cell = %Cell{} = resolve_id(group, id)
    cell2 = %Cell{} = resolve_id(group, id2)

    from_two_to_middle = diff(cell.coords, cell2.coords)
    new_one_coords = add(cell.coords, from_two_to_middle)
    place_cell(group, id1, new_one_coords)
  end

  defp place_between_cross(group, id, _, id1, nil, id2) do
    cell = %Cell{} = resolve_id(group, id)
    cell1 = %Cell{} = resolve_id(group, id1)

    from_one_to_middle = diff(cell.coords, cell1.coords)
    new_two_coords = add(cell.coords, from_one_to_middle)
    place_cell(group, id2, new_two_coords)
  end

  #

  defp place_between_cross(group, id, group1, id1, group2, id2) do
    cell = %Cell{} = resolve_id(group, id)
    cell1 = %Cell{} = resolve_id(group1, id1)
    cell2 = %Cell{} = resolve_id(group2, id2)

    middle_same_as_one? = group.origin == group1.origin
    middle_same_as_two? = group.origin == group2.origin
    one_same_as_two? = group2.origin == group1.origin

    case {middle_same_as_one?, middle_same_as_two?, one_same_as_two?} do
      {false, false, false} ->
        :unresolved

      {false, false, true} ->
        #
        # One and two are the same
        #
        middle_has_priority? = group_priority(group) > group_priority(group1)

        if middle_has_priority? do
          # Merge into middle
          would_be_middle_coords = halfway(cell1.coords, cell2.coords)
          transform_vec = diff(cell.coords, would_be_middle_coords)
          merge_groups(group, group1, transform_vec)
        else
          # Merge into 1
          new_middle_coords = halfway(cell1.coords, cell2.coords)
          transform_vec = diff(new_middle_coords, cell.coords)
          merge_groups(group1, group, transform_vec)
        end

      {false, true, _} ->
        #
        # Middle and two are the same
        #
        two_has_priority? = group_priority(group2) > group_priority(group1)
        from_middle_to_two = diff(cell2.coords, cell.coords)

        if two_has_priority? do
          # Merge into 2
          would_be_middle_coords = add(cell1.coords, from_middle_to_two)
          trasnsform_vec = diff(cell.coords, would_be_middle_coords)
          merge_groups(group2, group1, trasnsform_vec)
        else
          # Merge into 1
          from_middle_to_two = diff(cell2.coords, cell.coords)
          new_middle_coords = add(cell1.coords, from_middle_to_two)
          transform_vec = diff(new_middle_coords, cell.coords)
          merge_groups(group1, group2, transform_vec)
        end

      {true, false, _} ->
        #
        # Middle and one are the same
        #
        two_has_priority? = group_priority(group2) > group_priority(group1)
        from_middle_to_one = diff(cell1.coords, cell.coords)

        if two_has_priority? do
          new_middle_coords = add(cell2.coords, from_middle_to_one)
          transform_vec = diff(new_middle_coords, cell.coords)
          merge_groups(group2, group1, transform_vec)
        else
          new_two_coords = add(cell.coords, multiply(from_middle_to_one, -1))
          transform_vec = diff(new_two_coords, cell2.coords)
          merge_groups(group1, group2, transform_vec)
        end
    end
  end

  ##

  defp get_group(%Model{groups: groups}, origin) do
    case Map.get(groups, origin) do
      nil ->
        new_group(origin)

      group ->
        group
    end
  end

  defp get_groups_for_ids(model, [id, other_id]) do
    case {get_group_for_id(model, id), get_group_for_id(model, other_id)} do
      {nil, nil} ->
        origin = {:cell, min(id, other_id)}
        get_group(model, origin)

      {nil, group} ->
        group

      {group, nil} ->
        group

      {group1, group2} when group1.origin === group2.origin ->
        group1

      {group1, group2} ->
        {group1, group2}
    end
  end 

  defp get_groups_for_ids(model, [id, id1, id2]) do
    case {get_group_for_id(model, id), get_group_for_id(model, id1), get_group_for_id(model, id2)} do
      {nil, nil, nil} ->
        origin = {:cell, Enum.min([id, id1, id2])}
        get_group(model, origin)

      {nil, nil, group} ->
        group

      {nil, group, nil} ->
        group

      {group, nil, nil} ->
        group

      #

      {group, group1, nil} when group1.origin == group.origin ->
        group

      {group, nil, group2} when group2.origin == group.origin ->
        group

      {nil, group1, group2} when group2.origin == group1.origin ->
        group1

      #

      {group, group1, group2} when group1.origin === group.origin and group2.origin == group.origin ->
        group

      {group1, group2, group3} ->
        {group1, group2, group3}
    end
  end 

  defp get_group_for_id(%Model{groups: groups}, id) do
    Enum.find_value(
      groups, 
      fn {_source, group} ->
        group_for_id?(group, id) and group
      end
    )
  end

  defp new_group(origin) do
    %Group{origin: origin, matrix: %{}, alias2pos: %{}}
  end

  defp put_group(%Model{groups: groups} = model, result) do
    case result do
      %Group{} = group ->
        %{model | groups: Map.put(groups, group.origin, group)}

      {:merged, %Group{} = group ,{:delete, delete_origin}} ->
        {_, groups} = Map.pop!(groups, delete_origin)
        groups = %{groups | group.origin => group}
        %{model | groups: groups}

      :unresolved ->
        :unresolved
    end
  end

  ##

  defp group_for_id?(%Group{alias2pos: alias2pos}, id) do
    Map.has_key?(alias2pos, id)
  end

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
