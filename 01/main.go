package main

import (
	"bufio"
	//"fmt"
	"log"
	"os"
	"sort"
	"strconv"
)

func fib(n int) int {
	switch {
	case n < 0:
		panic("ahhhhh")
	case n < 2:
		return n
	default:
		return fib(n-1) + fib(n-2)
	}
}

func main() {
	f, err := os.Open("input.txt")
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()

	scanner := bufio.NewScanner(f)
	m := make(map[int]int)

	for scanner.Scan() {
		line := scanner.Text()
		number, err := strconv.Atoi(line)
		if err != nil {
			log.Fatal(err)
		}
		m[number] = m[number] + 1
	}

	//

	type kv struct {
		Key   int
		Value int
	}

	var ss []kv

	for k, v := range m {
		ss = append(ss, kv{k, v})
	}

	sort.Slice(ss, func(i, j int) bool {
		return ss[i].Value <= ss[j].Value
	})

	top := ss[:3]

	log.Printf("top: %v\n", top)

	prod := 1

	for _, kv := range top {
		log.Printf("mult %v\n", kv.Key)
		prod = prod * kv.Key
	}

	log.Printf("prod: %v", prod)
}
