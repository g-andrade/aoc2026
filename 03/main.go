package main

import (
	"bufio"
	"log"
	"os"
)

type cell struct {
	HasTree bool
}

type matrix struct {
	Rows   [][]cell
	Height int
	Width  int
}

type coords struct {
	I int
	J int
}

type square struct {
	TopLeft     coords
	BottomRight coords
}

func has_tree(m *matrix, pos coords) bool {
	if pos.I < 0 || pos.I >= m.Height || pos.J < 0 || pos.J >= m.Width {
		return false
	}

	c := &m.Rows[pos.I][pos.J]
	return c.HasTree
}

func check_square(c *cell, pos coords, m *matrix, acc *[]square) {
	if !c.HasTree {
		return
	}

	for tr_i := pos.I; tr_i < m.Height; tr_i++ {
		for tr_j := pos.J + 1; tr_j < m.Width; tr_j++ {
			tr_cell := &m.Rows[tr_i][tr_j]
			if !tr_cell.HasTree {
				continue
			}

			relative_i := tr_i - pos.I
			relative_j := tr_j - pos.J

			bl_pos := coords{pos.I + relative_j, pos.J - relative_i}
			br_pos := coords{bl_pos.I + relative_i, bl_pos.J + relative_j}

			//log.Printf("[%v] checking for %v, %v\n", pos, bl_pos, br_pos)

			if has_tree(m, bl_pos) && has_tree(m, br_pos) {
				s := square{pos, br_pos}
				*acc = append(*acc, s)
			}

		}
	}
}

func main() {
	f, err := os.Open("input.txt")
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()

	//

	scanner := bufio.NewScanner(f)
	var rows [][]cell

	for scanner.Scan() {
		line := scanner.Text()
		if err != nil {
			log.Fatal(err)
		}

		var row []cell

		for _, c := range line {
			if c == '\n' {
				break
			}
			has_tree := (c == '#')
			row = append(row, cell{has_tree})
		}
		rows = append(rows, row)
	}

	//

	m_height := len(rows)
	m_width := len(rows[0])
	m := matrix{rows, m_height, m_width}
	var i, j int
	var acc []square

	for _, row := range m.Rows {
		j = 0
		for _, c := range row {
			pos := coords{i, j}
			check_square(&c, pos, &m, &acc)
			j++
		}
		i++
	}

	log.Printf("Counted %d square(s)\n", len(acc))
}
