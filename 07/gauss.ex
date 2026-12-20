defmodule Gauss do
  @moduledoc """
  Gauss-Jordan elimination with exact rational arithmetic.

  Input: an Erlang :array of rows, each row an :array of integers.
  The last column of each row is the right-hand side.

      [a0, a1, ..., an-1, rhs]   means   a0*x0 + a1*x1 + ... = rhs

  Output: %{column_index => {numerator, denominator}} for every unknown
  the system pins down. Unknowns it can't determine are left out.
  Raises if the equations contradict each other.

  Rows are stored internally as sparse maps (column => value), since
  each puzzle rule only touches 1-3 unknowns.
  """

  def solve(matrix) do
    rows = :array.to_list(matrix) |> Enum.map(&to_sparse/1)
    ncols = matrix |> then(&:array.get(0, &1)) |> then(&:array.size/1)
    nvars = ncols - 1
    rows = Enum.map(rows, &rename_rhs(&1, nvars))

    {pending, pivots} =
      Enum.reduce(0..(nvars - 1), {rows, []}, fn col, {pending, pivots} ->
        case Enum.split_with(pending, &Map.has_key?(&1, col)) do
          {[], _} ->
            {pending, pivots}

          {[p | with_col], without_col} ->
            p = scale(p, inv(p[col]))
            with_col = Enum.map(with_col, &eliminate(&1, p, col))
            pivots = Enum.map(pivots, fn {c, r} -> {c, eliminate(r, p, col)} end)
            {without_col ++ with_col, [{col, p} | pivots]}
        end
      end)

    # Leftover rows must reduce to 0 = 0, otherwise the rules conflict.
    Enum.each(pending, fn row ->
      if Map.keys(row) == [:rhs], do: raise("inconsistent system")
    end)

    for {col, row} <- pivots, Map.keys(row) -- [col, :rhs] == [], into: %{} do
      {col, Map.get(row, :rhs, {0, 1})}
    end
  end

  @doc "Turn {n, d} into a float, or a string like \"10185\" / \"10185/2\"."
  def to_float({n, d}), do: n / d
  def to_string({n, 1}), do: Integer.to_string(n)
  def to_string({n, d}), do: "#{n}/#{d}"

  # --- row helpers -------------------------------------------------------

  defp to_sparse(arr) do
    :array.foldl(
      fn i, v, acc -> if v == 0, do: acc, else: Map.put(acc, i, {v, 1}) end,
      %{},
      arr
    )
  end

  defp rename_rhs(row, rhs_col) do
    case Map.pop(row, rhs_col) do
      {nil, row} -> row
      {v, row} -> Map.put(row, :rhs, v)
    end
  end

  defp scale(row, f), do: Map.new(row, fn {k, v} -> {k, mul(v, f)} end)

  # row := row - row[col] * pivot_row
  defp eliminate(row, pivot, col) do
    case Map.fetch(row, col) do
      :error ->
        row

      {:ok, f} ->
        Enum.reduce(pivot, row, fn {k, v}, acc ->
          nv = sub(Map.get(acc, k, {0, 1}), mul(f, v))
          if elem(nv, 0) == 0, do: Map.delete(acc, k), else: Map.put(acc, k, nv)
        end)
    end
  end

  # --- rationals as {num, den}, den > 0, always reduced -------------------

  defp norm({n, d}) do
    g = Integer.gcd(n, d)
    s = if d < 0, do: -1, else: 1
    {s * div(n, g), s * div(d, g)}
  end

  defp sub({a, b}, {c, d}), do: norm({a * d - c * b, b * d})
  defp mul({a, b}, {c, d}), do: norm({a * c, b * d})
  defp inv({a, b}), do: norm({b, a})
end
