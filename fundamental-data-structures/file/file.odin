package file

MAX_LENGTH :: 4096

@(private)
File_Data :: struct {
	len: int,
	a:   [MAX_LENGTH]u8,
}

File :: ^File_Data

Rider :: struct {
	f:   File,
	pos: int,
	eof: bool,
}

new_file :: proc(name: string) -> File {
	f := new(File_Data)
	return f
}

close :: proc(f: File) {
	free(f)
}

set :: proc(r: ^Rider, f: File, pos: int) {
	r.f = f
	r.eof = false
	if pos >= 0 {
		r.pos = pos <= f.len ? pos : f.len
	} else {
		r.pos = 0
	}
}

write :: proc(r: ^Rider, ch: u8) {
	if r.pos < MAX_LENGTH {
		r.f.a[r.pos] = ch
		r.pos += 1
		if r.pos > r.f.len {
			r.f.len = r.pos
		}
	} else {
		r.eof = true
	}
}

write_int :: proc(r: ^Rider, i: int) {
	for s in u8(0) ..< size_of(int) {
		write(r, u8(i >> (s * 8)))
	}
}

write_string :: proc(r: ^Rider, s: string) {
	write_int(r, len(s))
	for i in 0 ..< len(s) {
		write(r, s[i])
	}
}


read :: proc(r: ^Rider, ch: ^u8) {
	if r.pos < r.f.len {
		ch^ = r.f.a[r.pos]
		r.pos += 1
	} else {
		r.eof = true
	}
}

read_int :: proc(r: ^Rider, i: ^int) {
	buf: [size_of(int)]u8
	for i in 0 ..< size_of(int) {
		read(r, &buf[i])
	}

	i^ = transmute(int)buf
}
