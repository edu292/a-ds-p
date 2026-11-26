package boyer_moore

import "core:fmt"
import "core:os"
import "core:strings"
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

		index := search(text, seq)
		fmt.println("Index: ", index)

		fmt.println()
	}
}
