package boyer_moore

import "core:fmt"
import "core:os"
import "core:strings"

search :: proc(s, p: string) -> int {
	N := len(s)
	M := len(p)
	if M == 0 do return 0
	if M > N do return -1

	d: [128]int
	for i in 0 ..< 128 do d[i] = M
	for j in 0 ..< M - 1 do d[p[j]] = M - 1 - j

	i := M - 1
	j := M - 1
	k := i
	for j >= 0 && i < N {
		if s[k] == p[j] {
			k -= 1
			j -= 1
		} else {
			i += d[s[i]]
			j = M - 1
			k = i
		}
	}

	return j < 0 ? k + 1 : -1
}
