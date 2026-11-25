require "./spec_helper"

# Differential oracle for `Bubbles::List.default_filter` / `unsorted_filter`.
#
# The port re-implements `github.com/sahilm/fuzzy` (the module `vendor/bubbles`
# pins at v0.1.3) instead of taking a shard, so the expected values below come
# from the Go library itself for the same terms and targets:
#
#     fuzzy.Find(term, targets)        -> default_filter
#     fuzzy.FindNoSort(term, targets)  -> unsorted_filter
#
# They pin the observable contract: result order, matched rune indexes, and the
# dropped terms ("", "zz", "tart").
FILTER_TARGETS = [
  "Artichoke",
  "Baking Flour",
  "Bananas",
  "Barley",
  "Bean Sprouts",
  "Bitter Melon",
  "Black Cod",
  "Blood Orange",
  "Brown Sugar",
  "Cashew Apple",
  "Cat Food",
  "Coconut Milk",
  "Cucumber",
  "Curry Paste",
  "Grapefruit",
  "Green Onion",
  "Hazelnuts",
  "Honey Dew",
  "Horseradish",
  "Iced tea",
  "Jane's delight",
  "Kohlrabi",
  "Lemons",
  "Milk",
  "Nutella",
  "Oat Milk",
  "Persian Lemons",
  "Pineapple",
  "Quince",
  "Red velveteen",
  "Snow Peas",
  "Sweet Potato",
  "Unsalted Butter",
  "Watermelon",
  "Weißwurst",
  "Yuzu",
  "charm",
  "Charmbracelet",
]

describe Bubbles::List do
  it "matches sahilm/fuzzy for sorted matches" do
    expected = {
      "a" => [
        {0, [0]},
        {9, [7]},
        {3, [1]},
        {2, [1]},
        {10, [1]},
        {25, [1]},
        {16, [1]},
        {33, [1]},
        {36, [2]},
        {1, [1]},
        {6, [2]},
        {20, [1]},
        {14, [2]},
        {4, [2]},
        {24, [6]},
        {19, [7]},
        {21, [5]},
        {37, [2]},
        {27, [4]},
        {30, [7]},
        {8, [9]},
        {13, [7]},
        {18, [6]},
        {7, [8]},
        {31, [9]},
        {26, [5]},
        {32, [3]},
      ],
      "ab" => [
        {32, [3, 9]},
        {21, [5, 6]},
        {37, [2, 5]},
      ],
      "gro" => [
        {15, [0, 1, 6]},
      ],
      "Gr" => [
        {14, [0, 1]},
        {15, [0, 1]},
        {8, [8, 10]},
        {1, [5, 11]},
      ],
      "zz"    => [] of {Int32, Array(Int32)},
      ""      => [] of {Int32, Array(Int32)},
      "tart"  => [] of {Int32, Array(Int32)},
      "Charm" => [
        {36, [0, 1, 2, 3, 4]},
        {37, [0, 1, 2, 3, 4]},
      ],
    }

    expected.each do |term, want|
      got = Bubbles::List.default_filter(term, FILTER_TARGETS).map { |r| {r.index, r.matched_indexes} }
      got.should eq(want)
    end
  end

  it "matches sahilm/fuzzy for unsorted matches" do
    expected = {
      "a" => [
        {0, [0]},
        {1, [1]},
        {2, [1]},
        {3, [1]},
        {4, [2]},
        {6, [2]},
        {7, [8]},
        {8, [9]},
        {9, [7]},
        {10, [1]},
        {13, [7]},
        {14, [2]},
        {16, [1]},
        {18, [6]},
        {19, [7]},
        {20, [1]},
        {21, [5]},
        {24, [6]},
        {25, [1]},
        {26, [5]},
        {27, [4]},
        {30, [7]},
        {31, [9]},
        {32, [3]},
        {33, [1]},
        {36, [2]},
        {37, [2]},
      ],
      "e" => [
        {0, [8]},
        {3, [4]},
        {4, [1]},
        {5, [4]},
        {7, [11]},
        {9, [4]},
        {12, [6]},
        {13, [10]},
        {14, [4]},
        {15, [2]},
        {16, [3]},
        {17, [3]},
        {18, [4]},
        {19, [2]},
        {20, [3]},
        {22, [1]},
        {24, [3]},
        {26, [1]},
        {27, [3]},
        {28, [5]},
        {29, [1]},
        {30, [6]},
        {31, [2]},
        {32, [6]},
        {33, [3]},
        {34, [1]},
        {37, [9]},
      ],
    }

    expected.each do |term, want|
      got = Bubbles::List.unsorted_filter(term, FILTER_TARGETS).map { |r| {r.index, r.matched_indexes} }
      got.should eq(want)
    end
  end
end
