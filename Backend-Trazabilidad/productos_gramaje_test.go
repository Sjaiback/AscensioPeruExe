package main

import (
	"math"
	"testing"
)

func TestSharesFromGramsIgnoreClientPercent(t *testing.T) {
	got, err := compositionFromGrams([]garmentShare{{Code: "A", Grams: 150, Percent: 1, Waste: 25}, {Code: "B", Grams: 50, Percent: 99}})
	if err != nil {
		t.Fatal(err)
	}
	if got[0].Percent != 75 || got[1].Percent != 25 || got[0].Waste != 0 {
		t.Fatalf("unexpected shares %#v", got)
	}
	yarns := map[string][]garmentFiber{"A": {{Name: "Alpaca", Percent: 30}, {Name: "Wool", Percent: 70}}, "B": {{Name: "Alpaca", Percent: 20}, {Name: "Wool", Percent: 80}}}
	fibers, err := calculateGarmentFibers(got, yarns)
	if err != nil {
		t.Fatal(err)
	}
	if fibers[0].Name != "Wool" || fibers[0].Percent != 72.5 || fibers[1].Percent != 27.5 {
		t.Fatalf("unexpected fibers %#v", fibers)
	}
}

func TestSharesFromGramsRoundingAndValidation(t *testing.T) {
	got, err := compositionFromGrams([]garmentShare{{Code: "A", Grams: 1}, {Code: "B", Grams: 1}, {Code: "C", Grams: 1}})
	if err != nil {
		t.Fatal(err)
	}
	sum := 0
	for _, s := range got {
		sum += int(math.Round(s.Percent * 100))
	}
	if sum != 10000 || math.Abs(got[0].Percent-33.34) > .000001 {
		t.Fatalf("unbalanced shares %#v", got)
	}
	for _, rows := range [][]garmentShare{
		{}, {{Code: "A", Grams: 0}}, {{Code: "A", Grams: -1}}, {{Code: "A", Grams: math.NaN()}}, {{Code: "A", Grams: math.Inf(1)}},
		{{Code: "A", Grams: 0.000000001}}, {{Code: "A", Grams: 1.0001}}, {{Code: "A", Grams: 100001}},
		{{Code: "A", Grams: 1}, {Code: "A", Grams: 2}}, {{Code: "", Grams: 1}},
	} {
		if _, err := compositionFromGrams(rows); err == nil {
			t.Fatalf("accepted invalid gram weights %#v", rows)
		}
	}
}

func TestGramFibersUseActualWeightNotRoundedShare(t *testing.T) {
	rows := []garmentShare{{Code: "A", Grams: .001}, {Code: "B", Grams: 100000}}
	fibers, err := calculateGarmentFibers(rows, map[string][]garmentFiber{"A": {{Name: "Alpaca", Percent: 100}}, "B": {{Name: "Wool", Percent: 100}}})
	if err != nil {
		t.Fatal(err)
	}
	if len(fibers) != 1 || fibers[0].Name != "Wool" || fibers[0].Percent != 100 {
		t.Fatalf("unexpected tiny-weight rounding %#v", fibers)
	}
}
