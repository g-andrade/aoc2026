package main

import (
	//"bufio"
	"log"
	"maps"
	//"math"
	"os"
	"slices"
	"strconv"
	"strings"
)

//

type ActionType int

const (
	Append ActionType = iota
	Multiply
	Divide
	ReplaceDigits
	ConvertToOct
	RemoveRightmost
)

//

type Potential struct {
	Type ActionType
	Arg1 int
	Arg2 int
}

//

func parse(specs string) []Potential {
	split_specs := strings.Fields(specs)
	var potentials []Potential

	for _, button_spec := range split_specs {
		body := button_spec[1:(len(button_spec) - 1)]
		//log.Printf("body: %s", body)
		potentials = append(potentials, parse_spec_body(body))
	}

	return potentials
}

func parse_spec_body(body string) Potential {
	if body == "bksp" {
		return Potential{RemoveRightmost, 0, 0}
	} else if body == "oct" {
		return Potential{ConvertToOct, 0, 0}
	} else if body[0] == '*' {
		arg, err := strconv.Atoi(body[1:])
		if err != nil {
			log.Panic("ahhh")
		}
		return Potential{Multiply, arg, 0}
	} else if body[0] == '/' {
		arg, err := strconv.Atoi(body[1:])
		if err != nil {
			log.Panic("ahhh")
		}
		return Potential{Divide, arg, 0}
	}

	//

	split_res := strings.Split(body, "->")

	if len(split_res) == 2 {
		arg1, err1 := strconv.Atoi(split_res[0])
		if err1 != nil {
			log.Panic("ahhh")
		}

		arg2, err2 := strconv.Atoi(split_res[1])
		if err2 != nil {
			log.Panic("ahhhh")
		}

		return Potential{ReplaceDigits, arg1, arg2}
	}

	//

	arg, err := strconv.Atoi(body)

	if err != nil {
		log.Panic("ahhh")
	}

	return Potential{Append, arg, 0}
}

//

func simulate(potentials []Potential, current_val int, depth_left int, acc map[int]int) {
	prev_depth := acc[current_val]

	if prev_depth > 0 && prev_depth >= depth_left {
		return
	}

	acc[current_val] = max(prev_depth, depth_left)

	//

	if depth_left < 1 {
		return
	}

	//

	for _, potential := range potentials {
		modified_val := apply_action(current_val, potential)
		simulate(potentials, modified_val, depth_left-1, acc)
	}
}

func apply_action(current_val int, potential Potential) int {
	switch potential.Type {
	case Append:
		return act_append(current_val, potential.Arg1)
	case Multiply:
		return act_multiply(current_val, potential.Arg1)
	case Divide:
		return act_divide(current_val, potential.Arg1)
	case ReplaceDigits:
		return act_replace_digits(current_val, potential.Arg1, potential.Arg2)
	case ConvertToOct:
		return act_convert_to_oct(current_val)
	case RemoveRightmost:
		return act_remove_rightmost(current_val)
	}

	return -1
}

func act_append(val int, digit int) int {
	return (val * 10) + digit
}

func act_multiply(val int, arg int) int {
	return val * arg
}

func act_divide(val int, arg int) int {
	return val / arg
}

func act_replace_digits(val int, arg1 int, arg2 int) int {
	val_str := strconv.FormatInt(int64(val), 10)
	arg1_str := strconv.FormatInt(int64(arg1), 10)
	arg2_str := strconv.FormatInt(int64(arg2), 10)

	s := strings.ReplaceAll(val_str, arg1_str, arg2_str)
	modified_val, err := strconv.Atoi(s)
	if err != nil {
		log.Panic("ahhhh")
	}
	return modified_val
}

func act_convert_to_oct(val int) int {
	oct_value := strconv.FormatInt(int64(val), 8)
	modified_val, err := strconv.Atoi(oct_value)
	if err != nil {
		log.Panic("ahhhh")
	}
	return modified_val
}

func act_remove_rightmost(val int) int {
	return val / 10
}

//

func main() {
	specs, err := os.ReadFile("input.txt")
	if err != nil {
		log.Fatal(err)
	}

	potentials := parse(string(specs))
	acc := make(map[int]int)
	simulate(potentials, 0, 3, acc)

	vals := slices.Sorted(maps.Keys(acc))
	sum := 0
	for _, val := range vals {
		log.Printf("val: %s\n", val)
		sum += val
	}

	log.Printf("total: %d, sum %d\n", len(vals), sum)
}
