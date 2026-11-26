package main

import bm "../boyer_moore/"
import "core:testing"


replace :: proc(text: string, original, to_replace: []string) -> string {
	if len(original) != len(to_replace) {
		return ""
	}

	replaced := make([dynamic]u8, 0, len(text))
	cursor := 0
	for cursor < len(text) {
		best_idx := -1
		closest_target := len(text) - cursor
		for i in 0 ..< len(original) {
			target := original[i]
			distance := bm.search(text[cursor:], target)
			if distance == -1 {
				continue
			}

			if distance < closest_target {
				closest_target = distance
				best_idx = i
			}
		}

		if best_idx == -1 {
			append(&replaced, text[cursor:])
			break
		}

		append(&replaced, text[cursor:cursor + closest_target])
		append(&replaced, to_replace[best_idx])
		cursor += closest_target + len(original[best_idx])
	}

	return string(replaced[:])
}

@(test)
test_replace :: proc(t: ^testing.T) {
	Case :: struct {
		name:     string,
		input:    string,
		original: []string,
		target:   []string,
		expected: string,
	}

	cases := []Case {
		{
			name = "basic single replacement",
			input = "the quick brown fox",
			original = {"brown"},
			target = {"red"},
			expected = "the quick red fox",
		},
		{
			name = "multiple distinct words",
			input = "hello world, goodbye world",
			original = {"hello", "goodbye"},
			target = {"hi", "farewell"},
			expected = "hi world, farewell world",
		},
		{
			name = "simultaneous non-cascading replacement",
			input = "a b c",
			original = {"a", "b"},
			target = {"b", "c"},
			expected = "b c c",
		},
		{
			name = "punctuation adjacent to words",
			input = "foo, bar! (foo).",
			original = {"foo", "bar"},
			target = {"baz", "qux"},
			expected = "baz, qux! (baz).",
		},
		{name = "empty text", input = "", original = {"a"}, target = {"b"}, expected = ""},
		{
			name = "empty replacement lists",
			input = "unchanged text",
			original = {},
			target = {},
			expected = "unchanged text",
		},
		{
			name = "no matches found",
			input = "nothing matches here",
			original = {"missing", "absent"},
			target = {"found", "present"},
			expected = "nothing matches here",
		},
	}

	for c in cases {
		res := replace(c.input, c.original, c.target)
		defer delete(res)

		testing.expectf(t, res == c.expected, "[%s] got %q, expected %q", c.name, res, c.expected)
	}
}
