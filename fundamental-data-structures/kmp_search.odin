package main

import "core:fmt"
import "core:os"
import "core:strings"

search :: proc(p, s: string) -> int {
	M := len(p)
	N := len(s)
	if M == 0 do return 0

	shift := make([]int, M)
	defer delete(shift)
	shift[0] = -1
	for j, k := 0, -1; j < M - 1; {
		if k >= 0 && p[j] != p[k] {
			k = shift[k]
		} else {
			j += 1
			k += 1
			shift[j] = p[j] != p[k] ? k : shift[k]
		}
	}

	i := 0
	j := 0
	for j < M && i < N {
		if j >= 0 && s[i] != p[j] {
			j = shift[j]
		} else {
			i += 1
			j += 1
		}
	}

	return j == M ? i - M : -1
}

read_line :: proc(buf: ^[dynamic]byte) -> (line: string, ok: bool) {
	clear(buf)

	for {
		old_len := len(buf)
		if old_len == cap(buf) {
			reserve(buf, cap(buf) * 2)
		}
		non_zero_resize(buf, cap(buf))

		n, err := os.read(os.stdin, buf[old_len:])
		if err != nil || n == 0 {
			return "", false
		}

		if n > 0 {
			if nl := strings.index_byte(string(buf[old_len:]), '\n'); nl != -1 {
				return string(buf[:old_len + nl]), true
			}
		}
	}
}

main :: proc() {
	defer free_all(context.temp_allocator)

	text_buf := make([dynamic]byte, 0, 64, context.temp_allocator)
	seq_buf := make([dynamic]byte, 0, 64, context.temp_allocator)

	for {
		fmt.print("Text: ")
		text := read_line(&text_buf) or_break

		fmt.print("Sequence: ")
		seq := read_line(&seq_buf) or_break

		index := search(seq, text)
		fmt.println("Index: ", index)

		fmt.println()
	}
}
