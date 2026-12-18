package main

import (
	"bufio"
	"cmp"
	"log"
	"maps"
	"math"
	"os"
	"slices"
	"strings"
)

//

type ScanType int

const (
	LeftToRight ScanType = iota
	RightToLeft
	BottomToTop
	TopToBottom
)

//

type Puzzle struct {
	Vertices map[string]*Vertex
}

type Vertex struct {
	Name        string
	Connections map[string]int
	HasCoords   bool
	Coords Vec2
	TransformApplied bool
	TransformedCoords Vec2
}

type Vec2 struct {
	X int
	Y int
}

//

func resolve_name(puzzle *Puzzle, name string) *Vertex {
	vertex, ok := puzzle.Vertices[name]

	if !ok {
		vertex = &Vertex{Name: name, Connections: make(map[string]int)}
		puzzle.Vertices[name] = vertex
	}

	return vertex
}

//

func connect(a, b *Vertex) {
	a.Connections[b.Name] = 1
	b.Connections[a.Name] = 1
}

//

func parse_and_fill(puzzle *Puzzle, line string) {
	parts := strings.Split(line, "-")
	a_name := parts[0]
	b_names := strings.Split(parts[1], ",")

	a_vertex := resolve_name(puzzle, a_name)

	for _, b_name := range b_names {
		b_vertex := resolve_name(puzzle, b_name)
		connect(a_vertex, b_vertex)
	}
}

//

func prune(puzzle *Puzzle) {
	for {
		outer_vertices := filter_outer_vertices(puzzle)

		if len(outer_vertices) <= 1 {
			break
		}

		for _, vertex := range outer_vertices {
			remove_vertex(puzzle, vertex)
		}
	}

	//

	log.Printf("vertices left:\n")
	for _, vertex := range puzzle.Vertices {
		log.Printf("* %v", *vertex)
	}
}

//

func filter_outer_vertices(puzzle *Puzzle) []*Vertex {
	var arr []*Vertex

	for _, vertex := range puzzle.Vertices {
		if len(vertex.Connections) <= 3 {
			arr = append(arr, vertex)
		}
	}

	return arr
}

//

func remove_vertex(puzzle *Puzzle, vertex *Vertex) {
	delete(puzzle.Vertices, vertex.Name)

	for b_name, _ := range vertex.Connections {
		b_vertex := puzzle.Vertices[b_name]
		delete(b_vertex.Connections, vertex.Name)
	}

	vertex.Connections = make(map[string]int)
}

//

/*func line_until_next_corner(puzzle *Puzzle, corner *Vertex) {
	var line []*Vertex
	var line_names map[string]int

	corner.HasCoords = true
	corner.Coords = Vec2{0, 0}

	line = append(line, corner)
	line_names[corner.Name] = 1

	start := corner

	for {
		next := next_in_line(puzzle, start, line_names)
	}

}

func next_in_line(puzzle *Puzzle, current *Vertex, line_names map[string]int) *Vertex {
	var next_right *Vertex
	var next_below *Vertex

	for conn_name, _ := range current.Connections {
		if conn_name == current.Name {
			continue
		}

		neighbour := puzzle.Vertices[conn_name]

		if len(neighbour.Connections) <= 3 {
			next_right = neighbour
		} else {
			next_below = neighbour
		}
	}



}*/

func algo(puzzle *Puzzle) {
	//var names_positioned map[string]int

	initial_corner := find_corner(puzzle)
	bottom_exp, right_exp := initial_expanders(puzzle, initial_corner)

	assign_coords(initial_corner, 0, 0)
	assign_coords(bottom_exp, 0, 1)
	assign_coords(right_exp, 1, 0)

	/*add_name(&names_positioned, initial_corner)
	add_name(&names_positioned, bottom_exp)
	add_name(&names_positioned, right_exp)*/

	for {
		//log.Printf("right exp %v, bottom exp %v\n", *right_exp, *bottom_exp)

		expanded_horiz := (right_exp != nil) && vertical_expansion(puzzle, right_exp)
		expanded_vert := (bottom_exp != nil) && horizontal_expansion(puzzle, bottom_exp)

		if !expanded_horiz && !expanded_vert {
			break
		} 

		if right_exp != nil {
			right_exp = advance_exp(puzzle, right_exp, true)
		}

		if bottom_exp != nil {
			bottom_exp = advance_exp(puzzle, bottom_exp, false)
		}
	}
}

func find_corner(puzzle *Puzzle) *Vertex {
	seq := maps.Values(puzzle.Vertices)
	arr := slices.SortedFunc(seq, func(a, b *Vertex) int {
		return cmp.Compare(a.Name, b.Name)
	})

	for _, vertex := range arr {
		if len(vertex.Connections) == 2 {
			//log.Printf("picked %v!", *vertex)
			return vertex
		}
	}
	return nil
}

func initial_expanders(puzzle *Puzzle, initial_corner *Vertex) (*Vertex, *Vertex) {
	var bottom_exp *Vertex
	var right_exp *Vertex

	for neigh_name, _ := range initial_corner.Connections {
		neighbour := puzzle.Vertices[neigh_name]

		if len(neighbour.Connections) <= 3 {
			if bottom_exp == nil {
				bottom_exp = neighbour
			} else {
				right_exp = neighbour
				break
			}
		}
	}

	return bottom_exp, right_exp
}

func advance_exp(puzzle *Puzzle, exp* Vertex, is_horizontal bool) *Vertex {
	for neigh_name, _ := range exp.Connections {
		neigh := puzzle.Vertices[neigh_name]

		if neigh.HasCoords {
			continue
		}

		if is_horizontal {
			assign_coords(neigh, exp.Coords.X + 1, exp.Coords.Y)
		} else {
			assign_coords(neigh, exp.Coords.X, exp.Coords.Y + 1)
		}
		return neigh
	}

	return nil
}

func assign_coords(vertex *Vertex, x int, y int) {
	vertex.HasCoords = true
	vertex.Coords = Vec2{x, y}
}

//

func horizontal_expansion(puzzle *Puzzle, current *Vertex) bool {
	created_connections := false

	for {
		next := next_to_connect(puzzle, current)

		if next == nil {
			break
		}

		created_connections = true
		assign_coords(next, current.Coords.X + 1, current.Coords.Y)
		log.Printf("next horiz is %v\n", *next)
		current = next
	}

	return created_connections
}

func vertical_expansion(puzzle *Puzzle, current *Vertex) bool {
	created_connections := false

	for {
		next := next_to_connect(puzzle, current)

		if next == nil {
			break
		}

		created_connections = true
		assign_coords(next, current.Coords.X, current.Coords.Y + 1)
		//log.Printf("next vert is %v\n", *next)
		current = next
	}

	return created_connections
}

func next_to_connect(puzzle *Puzzle, vertex *Vertex) *Vertex {
	for neigh_name, _ := range vertex.Connections {
		neighbour := puzzle.Vertices[neigh_name]
		is_connected := false

		if neighbour.HasCoords {
			continue
		}

		for neighneigh_name, _ := range neighbour.Connections {
			neighneigh := puzzle.Vertices[neighneigh_name]
			if neighneigh.Name != vertex.Name && neighneigh.HasCoords {
				is_connected = true
				break
			}
		}

		if is_connected {
			return neighbour
		}
	}

	return nil
}

//

func print_puzzle(puzzle *Puzzle, transformed bool) {
	side := int(math.Sqrt(float64(len(puzzle.Vertices))))
	log.Printf("side: %d\n", side)
	rows := make([][]string, side)

	for _, vertex := range puzzle.Vertices {
		if ! vertex.HasCoords {
			continue
		}

		x := vertex.Coords.X
		y := vertex.Coords.Y

		if transformed {
			x = vertex.TransformedCoords.X
			y = vertex.TransformedCoords.Y
		}

		//log.Printf("side %d, x %d, y %d\n", side, x, y)

		row_idx := side - y - 1
		col_idx := x

		row := rows[row_idx]

		if row == nil || len(row) == 0 {
			row = make([]string, side)
			rows[row_idx] = row
		}

		row[col_idx] = vertex.Name
	}

	//

	acc := "\n--------\n"

	for _, row := range rows {
		for _, name := range row {
			acc += name
			padding := max(0, 6 - len(name))
			acc += strings.Repeat(" ", padding)
		}
		acc += "\n\n"
	}

	acc += "-----------\n"

	log.Printf("%s", acc)
}

//

func transform_puzzle(puzzle *Puzzle, name1 string, coords1 Vec2, name2 string, coords2 Vec2, name3 string, coords3 Vec2) {
	side := int(math.Sqrt(float64(len(puzzle.Vertices))))
	//vertex1 := initial_transform(puzzle, name1, coords1)
	//vertex2 := initial_transform(puzzle, name2, coords2)

	vertex1 := puzzle.Vertices[name1]

	offsetLR := vertex1.Coords.X
	offsetRL := side - offsetLR - 1

	offsetBT := vertex1.Coords.Y
	offsetTB := side - offsetBT - 1

	//

	scan_a := LeftToRight

	if (coords1.X == offsetLR) {
	} else if (coords1.X == offsetRL) {
		scan_a = RightToLeft
	} else if (coords1.X == offsetBT) {
		scan_a = BottomToTop
	} else {
		scan_a = TopToBottom
	}

	//

	scan_b := BottomToTop

	if (coords1.Y == offsetBT) {
	} else if (coords1.Y == offsetTB) {
		scan_b = TopToBottom
	} else if (coords1.Y == offsetLR) {
		scan_b = LeftToRight
	} else {
		scan_b = RightToLeft
	}

	//

	for _, vertex := range puzzle.Vertices {
		apply_transform(vertex, scan_a, scan_b, side)
	}

	//

	//vertex1 := puzzle.Vertices[name2]
	log.Printf("vertex 1 transformed coords %v, expected %v\n", vertex1.TransformedCoords, coords1)

	vertex2 := puzzle.Vertices[name2]
	log.Printf("vertex 2 transformed coords %v, expected %v\n", vertex2.TransformedCoords, coords2)

	vertex3 := puzzle.Vertices[name3]
	log.Printf("vertex 3 transformed coords %v, expected %v\n", vertex3.TransformedCoords, coords3)

}

func apply_transform(vertex *Vertex, scan_a ScanType, scan_b ScanType, side int) {
	before := vertex.Coords
	x := before.X
	y := before.Y

	if scan_a == LeftToRight {
		if scan_b == TopToBottom {
			y = side - before.Y - 1
		}
	} else if scan_b == RightToLeft {
		x = side - before.X - 1

		if scan_b == TopToBottom {
			y = side - before.Y - 1
		}
	} else if scan_a == BottomToTop {
		x = before.Y

		if scan_b == LeftToRight {
			y = before.X
		} else {
			y = side - before.X - 1
		}
	} else {
		x = side - before.Y - 1

		if scan_b == LeftToRight {
			y = before.X
		} else {
			y = side - before.X - 1
		}
	}

	vertex.TransformedCoords = Vec2{x, y}
	vertex.TransformApplied = true
}

//

func transform_puzzle2(puzzle *Puzzle, name1 string, coords1 Vec2, name2 string, coords2 Vec2, name3 string, coords3 Vec2) {
	//side := int(math.Sqrt(float64(len(puzzle.Vertices))))

	vertex1 := puzzle.Vertices[name1]
	vertex2 := puzzle.Vertices[name2]
	vertex3 := puzzle.Vertices[name3]

	diff_a := vector_diff(vertex2.Coords, vertex1.Coords)
	diff_b := vector_diff(coords2, coords1)

	log.Printf("diff_a %v, diff_b %v", diff_a, diff_b)

	//

	rotation_angle := math.Atan2(float64(diff_b.Y), float64(diff_b.X)) - math.Atan2(float64(diff_a.Y), float64(diff_a.X))

	//vertex2026 := puzzle.Vertices["2026"]
	//vector2026 := vector_diff(vertex2026.Coords, vertex1.Coords)

	diff_test2 := vector_diff(vertex2.Coords, vertex1.Coords)
	rotated_diff2 := rotate_vec(diff_test2, rotation_angle)
	blabla2 := vector_add(coords1, rotated_diff2)

	diff_test := vector_diff(vertex3.Coords, vertex1.Coords)
	rotated_diff := rotate_vec(diff_test, rotation_angle)
	blabla := vector_add(coords1, rotated_diff)

	log.Printf("blabla2: got %v, expected %v (angle %v)\n", blabla2, coords2, rotation_angle)
	log.Printf("blabla3: got %v, expected %v (angle %v)\n", blabla, coords3, rotation_angle)

	

	//


	//

	//vertex1 := puzzle.Vertices[name2]
	//log.Printf("vertex 1 transformed coords %v, expected %v\n", vertex1.TransformedCoords, coords1)

	//log.Printf("vertex 2 transformed coords %v, expected %v\n", vertex2.TransformedCoords, coords2)

	//log.Printf("vertex 3 transformed coords %v, expected %v\n", vertex3.TransformedCoords, coords3)

	//

	//diff_test := vector_diff(vertex2.TransformedCoords, vertex1.TransformedCoords)
	//log.Printf("diff test: %v\n", diff_test)

}

func vector_diff(a Vec2, b Vec2) Vec2 {
	return Vec2{a.X - b.X, a.Y - b.Y}
}

func vector_add(a Vec2, b Vec2) Vec2 {
	return Vec2{a.X + b.X, a.Y + b.Y}
}

func rotate_vec(v Vec2, angle float64) Vec2 {
	x := int(float64(v.X) * math.Cos(angle))
	y := int(float64(v.Y) * math.Sin(angle))
	return Vec2{x, y}
}

//

func main() {
	f, err := os.Open("input.txt")
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()

	//

	scanner := bufio.NewScanner(f)
	puzzle := Puzzle{make(map[string]*Vertex)}

	for scanner.Scan() {
		line := scanner.Text()
		if err != nil {
			log.Fatal(err)
		}
		line = strings.TrimSpace(line)

		if line == "" {
			continue
		}

		parse_and_fill(&puzzle, line)
	}

	//

	algo(&puzzle)
	print_puzzle(&puzzle, false)

	transform_puzzle2(&puzzle, "1", Vec2{47,30}, "2", Vec2{29,59}, "3", Vec2{56,35})

	//print_puzzle(&puzzle, true)
	//prune(&puzzle)
}
