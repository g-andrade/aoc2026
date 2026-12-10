package main

import (
	//"fmt"
	"log"
	"os"
)

//func fib(n int) int {
//	switch {
//	case n < 0:
//		panic("ahhhhh")
//	case n < 2:
//		return n
//	default:
//		return fib(n-1) + fib(n-2)
//	}
//}

func main() {
	prog, err := os.ReadFile("input.txt")
	if err != nil {
		log.Fatal(err)
	}

	offsets := map[byte]int{
		'r': 0,
		'o': 1,
		'y': 2,
		'g': 3,
		'b': 4,
		'v': 5,
	}

	pos := 0
	travel := 0

	for _, r := range prog {
		if r == '\n' {
			break
		}

		log.Printf("rune %c\n", r)
		offset := offsets[r]
		log.Printf("raw offset: %d\n", offset)

		travel_diff := 0

		if offset > pos {
			travel_diff = offset - pos
		} else if offset == pos {
			travel_diff = len(offsets)
		} else {
			travel_diff = (len(offsets) - pos) + offset
		}

		pos = offset

		log.Printf("travel_diff %d\n", travel_diff)
		log.Printf("-------\n")

		travel += travel_diff
	}

	log.Printf("final pos: %d\n", pos)
	log.Printf("total travel: %d\n", travel)
}
