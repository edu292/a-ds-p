package main

import "core:fmt"

power :: proc(n: int) {
	d := make([]int, n)
	defer delete(d)

	for k in 0 ..< n {
		fmt.print(".")
		r := 0
		for i in 0 ..< k {
			r = 10 * r + d[i]
			d[i] = r / 2
			r = r % 2
			fmt.print(d[i])
		}
		d[k] = 5
		fmt.println("5")
	}
}

main :: proc() {
	power(10)
}
