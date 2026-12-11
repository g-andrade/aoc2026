package main

import (
	"bufio"
	"log"
	//"math"
	"os"
	"strings"
)

/*type element struct {
	Code rune
	Len int
}

type barcode struct {
	Sequence []element
	Len int
	ShortestMatch expansion
}

type expansion struct {
	Pattern string
	SequenceI int
}

//

func expand_element(b* barcode, base_exp *expansion) []expansion {
	el := &b.Sequence[base_exp.SequenceI]

	if len(b.ShortestMatch.Pattern) > len(base_exp.Pattern) + 1 {
		return []expansion{}
	}

	if (el.Code != '?') {
		pat := base_exp.Pattern + string(el.Code)
		exp := expansion{pat, base_exp.SequenceI + 1}
		return []expansion{exp}
	}

	var array []expansion

	if (base_exp.SequenceI < len(b.Sequence) - 1) {
		next_el := &b.Sequence[base_exp.SequenceI + 1]
		pat := base_exp.Pattern + string(next_el.Code)
		exp := expansion{pat, base_exp.SequenceI + 2}
		array = append(array, exp)
	}

	for _, c := range []rune{'r', 'o', 'y', 'g', 'b', 'v'} {
		pat := base_exp.Pattern + string(c)
		exp := expansion{pat, base_exp.SequenceI + 1}
		array = append(array, exp)
	}

	return array
}

//

func brute_force(b *barcode, base_exp* expansion) {
	if base_exp.SequenceI > len(b.Sequence) {
		panic("ahhhh")
	}

	if base_exp.SequenceI == len(b.Sequence) {
		//log.Printf("end of the road: %v\n", base_exp)

		if len(base_exp.Pattern) < len(b.ShortestMatch.Pattern) {
			b.Matches = append(b.Matches, *base_exp)
		}
	}

	//

	for _, exp := range expand_element(b, base_exp) {
		brute_force(b, &exp)
	}

}*/

//

/*func handle_barcode(b *barcode) {
	//base_exp := expansion{"", 0}
	//brute_force(b, &base_exp)
}*/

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
	f, err := os.Open("input.txt")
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

		//prev_code := rune(line[0])
		//rlen := 1
		//var sequence []element

		//for _, code := range line[1:] {
		//	if code != prev_code {
		//		sequence = append(sequence, element{prev_code, rlen})
		//		rlen = 1
		//		prev_code = code
		//	} else {
		//		rlen++
		//	}
		//}

		//sequence = append(sequence, element{prev_code, rlen})
		//b := barcode{sequence, len(line), expansion{"NO MATCH", 99999}}
		//handle_barcode(&b)
	}

	//

	log.Printf("total: %d\n", total)

}
