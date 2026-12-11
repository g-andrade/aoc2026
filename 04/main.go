package main

import (
	"bufio"
	"log"
	//"math"
	"os"
	"strings"
)

//

func check_barcode(barcode string) int {
	for pat_len := 1; pat_len <= len(barcode); pat_len++ {
		if check_pattern_len(barcode, pat_len) {
			return pat_len
		}
	}
	return -1
}

func check_pattern_len(barcode string, pat_len int) bool {
	//nr_of_buckets := int(math.Ceil(float64(len(barcode)) / float64(pat_len)))
	nr_of_buckets := pat_len
	buckets := make([]map[rune]int, nr_of_buckets)

	for i, c := range barcode {
		if c != '?' {
			bucket_i := i % pat_len
			bucket := buckets[bucket_i]

			if bucket == nil {
				bucket = make(map[rune]int)
				buckets[bucket_i] = bucket
			}

			bucket[c]++

			if len(bucket) > 1 {
				return false
			}
		}
	}

	return true
}

//

func main() {
	f, err := os.Open("input2.txt")
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()

	//

	scanner := bufio.NewScanner(f)
	total := 0

	for scanner.Scan() {
		line := scanner.Text()
		if err != nil {
			log.Fatal(err)
		}
		line = strings.TrimSpace(line)

		if line == "" {
			continue
		}

		pat_len := check_barcode(line)

		if pat_len < 0 {
			log.Panic("ahhhh")
		}

		log.Printf("pattern \"%s\": %d", line, pat_len)
		total += pat_len
	}

	//

	log.Printf("total: %d\n", total)

}
