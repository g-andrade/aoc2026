package main

import (
	"bufio"
	"log"
	"os"
	"strconv"
	"strings"
)

//

func parse_int64_or_panic(str string) int64 {
	i, err := strconv.ParseInt(str, 10, 64)

	if err != nil {
		panic("ahhhhh")
	}

	return int64(i)
}

func gen_one(seed string, into_pos int64) rune {
	var into_l, from_l, step_nr, pos int64

	// Inefficient to do one rune at a time but easier to think about

	step_nr = 1
	into_l = int64(len(seed))

	for {
		new_into_l := into_l + step_nr

		if new_into_l <= into_pos {
			//log.Printf("expanding: from [%v, %v[, into [%v, %v[, step_nr %v", from_l, from_l + step_nr, into_l, into_l + step_nr, step_nr)
			from_l++
			into_l = new_into_l
			step_nr++
			continue
		}

		into_offset := into_pos - into_l
		from_offset := step_nr - into_offset - 1
		pos = from_l + from_offset

		for pos >= int64(len(seed)) {
			for into_l > pos {
				step_nr--
				from_l--
				into_l -= step_nr
			}

			into_offset = pos - into_l
			from_offset = step_nr - into_offset - 1

			//log.Printf("SHRINK: from [%v, %v[, into [%v, %v[, step_nr %v [pos %v, into offset %v]", from_l, from_l + step_nr, into_l, into_l + step_nr, step_nr, pos, from_offset)

			pos = from_l + from_offset
			//into_l = from_l
		}
		//log.Printf("SHRINK end: from [%v, %v[, into [%v, %v[, step_nr %v [pos %v]", from_l, from_l + step_nr, into_l, into_l + step_nr, step_nr, pos)
		break
	}

	//

	log.Printf("rune at position %v: %c", into_pos, seed[pos])
	return rune(seed[pos])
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
	var lines []string

	for scanner.Scan() {
		line := scanner.Text()
		line = strings.TrimSpace(line)

		if line == "" {
			continue
		}
		lines = append(lines, line)
	}

	//

	seed := lines[0]
	password_start := 100000000000000 + parse_int64_or_panic(lines[1]) - 1
	password_length := parse_int64_or_panic(lines[2])

	var pw_runes []rune

	for i := password_start; i < password_start+password_length; i++ {
		pw_runes = append(pw_runes, gen_one(seed, i))
	}
	log.Printf("password: %v", string(pw_runes))
}
