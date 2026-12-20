package main

import (
	"bufio"
	//"cmp"
	"log"
	//"maps"
	//"math"
	"os"
	"slices"
	"strconv"
	"strings"
)

//

func parse_int_or_panic(str string) int {
	i, err := strconv.ParseInt(str, 10, 16)

	if err != nil {
		panic("ahhhhh")
	}

	return int(i)
}

func gen_data(seed string, min_length int) string {
	data_array := []rune(seed)
	data_array = slices.Grow(data_array, min_length - len(seed))
	data_array = data_array[:min_length]

	step_nr := 1
	data_len := len(seed)

	for data_len < min_length {
		substr_end := step_nr - 2
		substr_len := step_nr
		substr_start := substr_end + substr_len

		for i := substr_start; i > substr_end && data_len < min_length; i-- {
			data_array[data_len] = data_array[i]
			data_len++
		}

		step_nr++
	}

	return string(data_array)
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
	password_start := parse_int_or_panic(lines[1]) - 1
	password_length := parse_int_or_panic(lines[2])
	pw_data := gen_data(seed, password_start + password_length)
	log.Printf("pw_data: %v", pw_data)

	password := pw_data[password_start:(password_start + password_length)]
	log.Printf("password: %s", password)
}
