package main

import "core:slice"
import "core:testing"

MAX_N :: 30

Respondent :: struct {
	name, firstname: string,
}

Response :: struct {
	using Respondent: Respondent,
	male:             bool,
	age:              int,
	choices:          [5]int,
}

Category :: enum {
	FemaleUnder20, // 0b00 (0)
	FemaleOver20, // 0b01 (1)
	MaleUnder20, // 0b10 (2)
	MaleOver20, // 0b11 (3)}
}

Hit_Count :: struct {
	id:    int,
	count: int,
}

Poll_Result :: struct {
	top_hits:   []Hit_Count,
	categories: [Category][]Respondent,
}

destroy_poll_result :: proc(res: Poll_Result) {
	delete(res.top_hits)
	for cat in Category {
		delete(res.categories[cat])
	}
}

get_category :: proc(male: bool, age: int) -> Category {
	idx := (int(male) << 1) | int(age > 20)
	return Category(idx)
}

hit_count_cmp :: proc(a, b: Hit_Count) -> bool {
	return a.count > b.count
}

process_poll :: proc(responses: []Response) -> Poll_Result {
	hits_categories: [Category][MAX_N]Hit_Count
	first_place_responses: [Category][MAX_N][dynamic]int
	defer {
		for cat in Category {
			for i in 0 ..< MAX_N {
				delete(first_place_responses[cat][i])
			}
		}
	}

	for response, response_idx in responses {
		category := get_category(response.male, response.age)
		for hit_id, choice_idx in response.choices {
			hit_idx := hit_id - 1
			if choice_idx == 0 {
				append(&first_place_responses[category][hit_idx], response_idx)
			}

			hit_count := &hits_categories[category][hit_idx]
			hit_count.id = hit_id
			hit_count.count += 1
		}
	}

	hits_total: [MAX_N]Hit_Count
	top_3_respondents_category: [Category][dynamic]Respondent
	for category in Category {
		hits_category := hits_categories[category]
		slice.sort_by(hits_category[:], hit_count_cmp)
		for hit, hit_rank in hits_category {
			if hit.count == 0 do break

			hit_idx := hit.id - 1
			hit_total := &hits_total[hit_idx]
			hit_total.count += hit.count
			hit_total.id = hit.id

			if hit_rank >= 3 {
				continue
			}

			for response_id in first_place_responses[category][hit_idx] {
				response := responses[response_id]
				append(
					&top_3_respondents_category[category],
					Respondent{name = response.name, firstname = response.firstname},
				)
			}
		}
	}

	slice.sort_by(hits_total[:], hit_count_cmp)
	top_hits := make([dynamic]Hit_Count)
	for hit in hits_total {
		if hit.count == 0 {
			break
		}
		append(&top_hits, hit)
	}

	result := Poll_Result {
		top_hits = top_hits[:],
	}
	for cat in Category {
		result.categories[cat] = top_3_respondents_category[cat][:]
	}

	return result}

@(test)
test_poll_popularity_and_omission :: proc(t: ^testing.T) {
	responses := []Response {
		{
			Respondent = {name = "Silva", firstname = "Ana"},
			male = false,
			age = 19,
			choices = {1, 2, 3, 4, 5},
		},
		{
			Respondent = {name = "Souza", firstname = "Beto"},
			male = true,
			age = 25,
			choices = {2, 3, 4, 5, 6},
		},
		{
			Respondent = {name = "Lima", firstname = "Carla"},
			male = false,
			age = 30,
			choices = {3, 4, 5, 6, 7},
		},
	}

	res := process_poll(responses)
	defer destroy_poll_result(res)

	// Hits mentioned:
	// 3, 4, 5 -> 3 times each
	// 2, 6    -> 2 times each
	// 1, 7    -> 1 time each
	// Remaining 23 hits (0 mentions) must be omitted
	testing.expect_value(t, len(res.top_hits), 7)

	if len(res.top_hits) == 7 {
		// Top 3 must have count 3
		testing.expect_value(t, res.top_hits[0].count, 3)
		testing.expect_value(t, res.top_hits[1].count, 3)
		testing.expect_value(t, res.top_hits[2].count, 3)

		// Bottom 2 must have count 1
		testing.expect_value(t, res.top_hits[5].count, 1)
		testing.expect_value(t, res.top_hits[6].count, 1)
	}
}

@(test)
test_poll_demographic_categories_and_first_place_match :: proc(t: ^testing.T) {
	// Category 1: Male <= 20 (Boundary test: exact age 20 belongs here)
	// Top hits in this category:
	//   Hit 10: mentioned 3 times (1st place by P1, 2nd by P2, 1st by P3)
	//   Hit 20: mentioned 2 times (2nd by P1, 1st by P2)
	//   Hit 30: mentioned 2 times (3rd by P1, 2nd by P3)
	//   Hit 5:  mentioned 1 time  (1st place by P4 -> NOT in top 3 for this category)
	responses := []Response {
		// Male <= 20
		{
			Respondent = {name = "Alves", firstname = "Joao"},
			male = true,
			age = 20,
			choices = {10, 20, 30, 1, 2},
		}, // 1st choice = 10 (IN top 3) -> INCLUDE
		{
			Respondent = {name = "Costa", firstname = "Lucas"},
			male = true,
			age = 18,
			choices = {20, 10, 3, 4, 6},
		}, // 1st choice = 20 (IN top 3) -> INCLUDE
		{
			Respondent = {name = "Dias", firstname = "Pedro"},
			male = true,
			age = 15,
			choices = {10, 30, 7, 8, 9},
		}, // 1st choice = 10 (IN top 3) -> INCLUDE
		{
			Respondent = {name = "Melo", firstname = "Tiago"},
			male = true,
			age = 19,
			choices = {5, 11, 12, 13, 14},
		}, // 1st choice = 5 (NOT in top 3) -> EXCLUDE

		// Male > 20 (Boundary test: age 21 belongs here)
		{
			Respondent = {name = "Nunes", firstname = "Carlos"},
			male = true,
			age = 21,
			choices = {15, 16, 17, 18, 19},
		}, // 1st choice = 15 (IN top 3) -> INCLUDE

		// Female <= 20
		{
			Respondent = {name = "Pires", firstname = "Julia"},
			male = false,
			age = 20,
			choices = {25, 26, 27, 28, 29},
		}, // 1st choice = 25 (IN top 3) -> INCLUDE

		// Female > 20
		{
			Respondent = {name = "Ramos", firstname = "Maria"},
			male = false,
			age = 21,
			choices = {1, 2, 3, 4, 5},
		}, // 1st choice = 1 (IN top 3) -> INCLUDE
	}

	res := process_poll(responses)
	defer destroy_poll_result(res)

	// Male <= 20 should have Joao, Lucas, Pedro (and NOT Tiago)
	m_u20 := res.categories[.MaleUnder20]
	testing.expect_value(t, len(m_u20), 3)

	// Male > 20 should have Carlos
	m_o20 := res.categories[.MaleOver20]
	testing.expect_value(t, len(m_o20), 1)
	if len(m_o20) == 1 {
		testing.expect_value(t, m_o20[0], Respondent{name = "Nunes", firstname = "Carlos"})
	}

	// Female <= 20 should have Julia
	f_u20 := res.categories[.FemaleUnder20]
	testing.expect_value(t, len(f_u20), 1)
	if len(f_u20) == 1 {
		testing.expect_value(t, f_u20[0], Respondent{name = "Pires", firstname = "Julia"})
	}

	// Female > 20 should have Maria
	f_o20 := res.categories[.FemaleOver20]
	testing.expect_value(t, len(f_o20), 1)
	if len(f_o20) == 1 {
		testing.expect_value(t, f_o20[0], Respondent{name = "Ramos", firstname = "Maria"})
	}
}
