package main

import (
	//"fmt"
	"log"
	"os"
	"sort"
)

func calc_offset(target byte) int {
	offsets := map[byte]int{
		'r': 0,
		'o': 1,
		'y': 2,
		'g': 3,
		'b': 4,
		'v': 5,
	}

	return offsets[target]
}

func dist(pos, offset int) int {
	//log.Printf("raw offset: %d\n", offset)

	travel_diff := 0

	if offset > pos {
		travel_diff = offset - pos
	} else if offset == pos {
		travel_diff = 6
	} else {
		travel_diff = (6 - pos) + offset
	}

	return travel_diff
}

func main() {
	prog, err := os.ReadFile("input.txt")
	if err != nil {
		log.Fatal(err)
	}

	counts := make(map[byte]int)

	for _, r := range prog {
		if r == '\n' {
			break
		}

		counts[r]++
	}

	//

	type count_left struct {
		Rune   byte
		Offset int
		Count  int
	}

	var cls []count_left

	for r, c := range counts {
		cls = append(cls, count_left{r, calc_offset(r), c})
	}

	//

	pos := 0
	dist_travelled := 0

	for len(cls) > 0 {
		sort.Slice(cls, func(i, j int) bool {
			return dist(pos, cls[i].Offset) > dist(pos, cls[j].Offset)
		})

		max_pair := &cls[0]
		cls = cls[1:]

		if max_pair.Offset != pos {
			dist_travelled += dist(pos, max_pair.Offset)
			dist_travelled += 6 * (max_pair.Count - 1)
		} else {
			dist_travelled += 6 * max_pair.Count
		}

		pos = max_pair.Offset
	}

	log.Printf("distance travelled in re-arranged program: %d\n", dist_travelled)
}
