package main

import (
	"bufio"
	"log"
	//"math"
	"os"
	"strings"
)

//

type Puzzle struct {
	Vertices map[string]*Vertex
}

type Vertex struct {
	Name        string
	Connections map[string]int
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

	prune(&puzzle)
}
