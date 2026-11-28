package main

import "base:runtime"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:slice"
import "core:strings"
import "core:testing"
import "core:time"

Algorithm :: struct($T: typeid) {
	name: string,
	func: proc(data: []T),
}

Metrics :: struct {
	comparisons: int,
	moves:       int,
	duration:    time.Duration,
}

Heavy_Item :: struct {
	key:     int,
	payload: [31]int,
}

@(optimization_mode = "favor_size")
less_ordered :: #force_inline proc(a, b: $T) -> bool where T == int || T == string {
	if context.user_ptr != nil {
		(^Metrics)(context.user_ptr).comparisons += 1
	}
	return a < b
}

@(optimization_mode = "favor_size")
less_heavy :: #force_inline proc(a, b: Heavy_Item) -> bool {
	if context.user_ptr != nil {
		(^Metrics)(context.user_ptr).comparisons += 1
	}
	return a.key < b.key
}

less :: proc {
	less_ordered,
	less_heavy,
}

@(optimization_mode = "favor_size")
move :: #force_inline proc(dst: ^$T, val: T) {
	if context.user_ptr != nil {
		(^Metrics)(context.user_ptr).moves += 1
	}
	dst^ = val
}

@(optimization_mode = "favor_size")
swap :: #force_inline proc(a, b: ^$T) {
	if context.user_ptr != nil {
		(^Metrics)(context.user_ptr).moves += 3
	}
	a^, b^ = b^, a^
}

insertion_sort :: proc(data: []$T) {
	for i in 1 ..< len(data) {
		current := data[i]
		j := i
		for ; j > 0; j -= 1 {
			if less(data[j - 1], current) {
				break
			}
			move(&data[j], data[j - 1])
		}
		move(&data[j], current)
	}
}

binary_insertion :: proc(data: []$T) {
	for i in 1 ..< len(data) {
		current := data[i]
		r := i
		l := 0
		for r > l {
			m := (l + r) / 2
			if less(current, data[m]) {
				r = m
			} else {
				l = m + 1
			}
		}
		for j := i; j > r; j -= 1 do move(&data[j], data[j - 1])
		move(&data[r], current)
	}
}

selection_sort :: proc(data: []$T) {
	for i in 0 ..< len(data) - 1 {
		smallest_idx := i
		smallest := data[i]
		for j in i + 1 ..< len(data) {
			current := data[j]
			if less(current, smallest) {
				smallest = current
				smallest_idx = j
			}
		}

		swap(&data[smallest_idx], &data[i])
	}
}

bubble_sort :: proc(data: []$T) {
	for i in 1 ..< len(data) {
		for j := len(data) - 1; j >= i; j -= 1 {
			if less(data[j], data[j - 1]) {
				swap(&data[j], &data[j - 1])
			}
		}
	}
}

shaker_sort :: proc(data: []$T) {
	l := 1
	r := len(data) - 1
	k := r
	for r >= l {
		for j := r; j >= l; j -= 1 {
			if less(data[j], data[j - 1]) {
				swap(&data[j], &data[j - 1])
				k = j
			}
		}
		l = k + 1
		for j in l ..= r {
			if less(data[j], data[j - 1]) {
				swap(&data[j], &data[j - 1])
				k = j
			}
		}
		r = k - 1
	}
}

shell_sort :: proc(data: []$T) {
	gaps: [32]int = {
		0 = 1,
		1 = 4,
		2 = 10,
		3 = 23,
		4 = 57,
		5 = 132,
		6 = 301,
		7 = 701,
		8 = 1750,
	}
	count := 9

	for gaps[count - 1] < len(data) / 2 {
		gaps[count] = int(f64(gaps[count - 1]) * 2.25)
		count += 1
	}

	#reverse for gap in gaps {
		if gap > len(data) / 2 do continue

		for i in gap ..< len(data) {
			x := data[i]
			j := i
			for j >= gap && less(x, data[j - gap]) {
				move(&data[j], data[j - gap])
				j -= gap
			}

			move(&data[j], x)
		}
	}
}


heap_sort :: proc(data: []$T) {
	sift :: proc(data: []$T, start, end: int) {
		root := start
		val := data[root]
		for {
			child := 2 * root + 1
			if child > end do break

			if child + 1 <= end && less(data[child], data[child + 1]) {
				child += 1
			}

			if !less(val, data[child]) do break

			move(&data[root], data[child])
			root = child
		}

		move(&data[root], val)
	}

	n := len(data)
	if n < 2 do return

	for start := (n - 2) / 2; start >= 0; start -= 1 do sift(data, start, n - 1)

	for end := n - 1; end > 0; end -= 1 {
		swap(&data[0], &data[end])
		sift(data, 0, end - 1)
	}
}

quick_sort :: proc(data: []$T) {
	rec :: proc(data: []$T, l, r: int) {
		if l >= r {
			return
		}

		i, j := l, r
		p := data[(l + r) / 2]

		for i <= j {
			for less(data[i], p) do i += 1
			for less(p, data[j]) do j -= 1

			if i > j do break

			swap(&data[i], &data[j])
			i += 1
			j -= 1
		}

		rec(data, l, j)
		rec(data, i, r)
	}

	rec(data, 0, len(data) - 1)
}

merge_sort :: proc(data: []$T) {
	n := len(data)
	scratch := make([]T, 2 * n)
	defer delete(scratch)
	for i in 0 ..< n do move(&scratch[i], data[i])

	up := true
	run_width := 1
	for run_width < n {
		step := 1
		remaining := n
		left_read, right_read, write_head, write_tail: int
		if up {
			left_read = 0
			right_read = n - 1
			write_head = n
			write_tail = 2 * n - 1
		} else {
			write_head = 0
			write_tail = n - 1
			left_read = n
			right_read = 2 * n - 1
		}

		for remaining != 0 {
			left_count := remaining >= run_width ? run_width : remaining
			remaining -= left_count
			right_count := remaining >= run_width ? run_width : remaining
			remaining -= right_count

			for left_count > 0 && right_count > 0 {
				if less(scratch[left_read], scratch[right_read]) {
					move(&scratch[write_head], scratch[left_read])
					write_head += step
					left_read += 1
					left_count -= 1
				} else {
					move(&scratch[write_head], scratch[right_read])
					write_head += step
					right_read -= 1
					right_count -= 1
				}
			}

			for right_count > 0 {
				move(&scratch[write_head], scratch[right_read])
				write_head += step
				right_read -= 1
				right_count -= 1
			}

			for left_count > 0 {
				move(&scratch[write_head], scratch[left_read])
				write_head += step
				left_read += 1
				left_count -= 1
			}

			step = -step
			write_head, write_tail = write_tail, write_head
		}

		up = !up
		run_width *= 2
	}

	offset := up ? 0 : n
	for i in 0 ..< n do move(&data[i], scratch[offset + i])
}
get_algorithms :: proc($T: typeid) -> [9]Algorithm(T) {
	return {
		{name = "insertion sort", func = insertion_sort},
		{name = "binary_insertion", func = binary_insertion},
		{name = "selection sort", func = selection_sort},
		{name = "bubble sort", func = bubble_sort},
		{name = "shaker sort", func = shaker_sort},
		{name = "shell sort", func = shell_sort},
		{name = "heap sort", func = heap_sort},
		{name = "quick sort", func = quick_sort},
		{name = "merge sort", func = merge_sort},
	}
}

verify_sorted :: proc(t: ^testing.T, algo_name, case_name: string, input, actual: []int) {
	expected := slice.clone(input, context.temp_allocator)
	slice.sort(expected)

	if len(actual) != len(expected) {
		testing.expectf(t, false, "[%s | %s] length mismatch", algo_name, case_name)
		return
	}

	for i in 0 ..< len(expected) {
		if actual[i] != expected[i] {
			testing.expectf(
				t,
				false,
				"[%s | %s] mismatch at index %d: expected %d, got %d\nInput:  %v\nOutput: %v",
				algo_name,
				case_name,
				i,
				expected[i],
				actual[i],
				input,
				actual,
			)
			return
		}
	}
}

@(test)
test_edge_cases :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	Test_Case :: struct {
		name: string,
		data: []int,
	}

	cases := []Test_Case {
		{name = "book", data = {44, 55, 12, 42, 94, 18, 6, 67}},
		{name = "empty", data = {}},
		{name = "single", data = {42}},
		{name = "two_sorted", data = {1, 2}},
		{name = "two_unsorted", data = {2, 1}},
		{name = "two_equal", data = {7, 7}},
		{name = "already_sorted", data = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}},
		{name = "reverse_sorted", data = {10, 9, 8, 7, 6, 5, 4, 3, 2, 1}},
		{name = "all_equal", data = {5, 5, 5, 5, 5, 5, 5, 5}},
		{name = "many_duplicates", data = {2, 0, 1, 2, 1, 0, 0, 2, 1, 0, 2, 1}},
		{name = "negatives_and_zero", data = {-10, 0, 5, -3, -10, 8, -1, 0, 3}},
		{name = "int_bounds", data = {max(int), min(int), 0, -1, 1, max(int), min(int)}},
		{name = "organ_pipe", data = {1, 3, 5, 7, 9, 8, 6, 4, 2, 0}},
		{name = "sawtooth", data = {1, 5, 1, 5, 1, 5, 1, 5, 1, 5}},
		{name = "outlier_end", data = {1, 2, 3, 4, 5, 6, 7, 8, 9, -99}},
		{name = "outlier_start", data = {99, 1, 2, 3, 4, 5, 6, 7, 8, 9}},
	}

	for algo in get_algorithms(int) {
		for tc in cases {
			actual := slice.clone(tc.data, context.temp_allocator)
			algo.func(actual)
			verify_sorted(t, algo.name, tc.name, tc.data, actual)
		}
		free_all(context.temp_allocator)
	}
}

@(test)
test_fuzz_algorithms :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	rng_state := rand.create(0xBEEF_1234)
	rng := rand.default_random_generator(&rng_state)

	sizes := []int{0, 1, 2, 3, 4, 7, 8, 15, 16, 17, 32, 64, 128}
	ranges := []int{2, 5, 50, 10_000}

	for algo in get_algorithms(int) {
		for size in sizes {
			for max_val in ranges {
				for trial in 0 ..< 5 {
					input := make([]int, size, context.temp_allocator)
					for i in 0 ..< size {
						input[i] = rand.int_max(max_val, rng) - (max_val / 2)
					}

					actual := slice.clone(input, context.temp_allocator)
					algo.func(actual)

					label := fmt.tprintf("fuzz_n=%d_range=%d_t=%d", size, max_val, trial)
					verify_sorted(t, algo.name, label, input, actual)
				}
			}
			free_all(context.temp_allocator)
		}
	}
}

benchmark_run :: proc(func: proc(data: []$T), input: []T) -> Metrics {
	work_time := slice.clone(input, context.temp_allocator)
	start := time.tick_now()
	func(work_time)
	elapsed := time.tick_since(start)

	work_count := slice.clone(input, context.temp_allocator)
	m: Metrics
	m.duration = elapsed

	ctx := context
	ctx.user_ptr = &m
	context = ctx
	func(work_count)

	return m
}

estimate_complexity :: proc(n1, ops1, n2, ops2: int) -> string {
	fn1, fops1 := f64(n1), f64(ops1)
	fn2, fops2 := f64(n2), f64(ops2)

	n_ratio := fn2 / fn1
	ops_ratio := fops2 / fops1
	exponent := math.log(ops_ratio, n_ratio)

	expected_nlogn_ratio := n_ratio * (math.log2(fn2) / math.log2(fn1))

	switch {
	case exponent < 1.05:
		return "O(N)"
	case ops_ratio <= expected_nlogn_ratio * 1.15:
		return "O(N log N)"
	case exponent < 1.45:
		return fmt.tprintf("O(N log^2 N) / O(N^%.2f)", exponent)
	case exponent < 1.85:
		return "O(N^1.5)"
	case exponent < 2.15:
		return "O(N^2)"
	case:
		return fmt.tprintf("O(N^%.1f)", exponent)
	}
}

MAX_RUN_TIME :: 50 * time.Millisecond
benchmark_type :: proc(
	sb: ^strings.Builder,
	title: string,
	$T: typeid,
	make_elem: proc(rng: rand.Generator) -> T,
) {
	sizes := []int{1000, 2000, 4000, 8000, 16000, 32000, 64000}

	rng_state := rand.create(42)
	rng := rand.default_random_generator(&rng_state)

	inputs := make([][]T, len(sizes), context.temp_allocator)
	for s, idx in sizes {
		arr := make([]T, s, context.temp_allocator)
		for i in 0 ..< s {
			arr[i] = make_elem(rng)
		}
		inputs[idx] = arr
	}

	fmt.sbprintln(sb, "\n======================================================")
	fmt.sbprintfln(sb, " %s (element size: %d bytes)", title, size_of(T))
	fmt.sbprintln(sb, "======================================================")

	for algo in get_algorithms(T) {
		results := make([]Metrics, len(sizes), context.temp_allocator)
		completed := 0

		for idx in 0 ..< len(sizes) {
			results[idx] = benchmark_run(algo.func, inputs[idx])
			completed += 1

			if completed >= 3 && results[idx].duration > MAX_RUN_TIME {
				break
			}
		}

		last := completed - 1
		est_big_o := estimate_complexity(
			sizes[0],
			results[0].comparisons + results[0].moves,
			sizes[last],
			results[last].comparisons + results[last].moves,
		)

		fmt.sbprintfln(sb, "\n[%s] — Complexity: %s", algo.name, est_big_o)
		fmt.sbprintfln(sb, "  %6s | %10s | %10s | %12s", "N", "Comps", "Moves", "Time")
		fmt.sbprintln(sb, "  -------+------------+------------+-------------")

		for s, idx in sizes {
			m := results[idx]
			fmt.sbprintfln(
				sb,
				"  % 6d | % 10d | % 10d | % 12v",
				s,
				m.comparisons,
				m.moves,
				m.duration,
			)
		}
	}
}

@(test)
benchmark :: proc(t: ^testing.T) {
	defer free_all(context.temp_allocator)

	sb := strings.builder_make(context.temp_allocator)

	benchmark_type(&sb, "TYPE 1: PRIMITIVE INT", int, proc(rng: rand.Generator) -> int {
		return rand.int_max(100_000, rng)
	})

	benchmark_type(
		&sb,
		"TYPE 2: HEAVY STRUCT",
		Heavy_Item,
		proc(rng: rand.Generator) -> Heavy_Item {
			return Heavy_Item{key = rand.int_max(100_000, rng)}
		},
	)

	benchmark_type(&sb, "TYPE 3: PREFIXED STRINGS", string, proc(rng: rand.Generator) -> string {
		return fmt.tprintf(
			"shared_prefix_forcing_deep_character_scans_000000000000_%08d",
			rand.int_max(100_000, rng),
		)
	})

	fmt.print(strings.to_string(sb))
}
