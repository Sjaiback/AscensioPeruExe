package store

import "testing"

func TestCheckoutShipping(t *testing.T) {
	for _, tc := range []struct {
		name, method   string
		subtotal, want float64
	}{
		{"home below threshold", "delivery", 349.99, 20},
		{"legacy checkout uses delivery rate", "", 160, 20},
		{"home at advertised threshold", "delivery", 350, 0},
		{"home above threshold", "delivery", 380, 0},
		{"pickup below threshold", "pickup", 160, 0},
		{"pickup above threshold", "pickup", 380, 0},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, err := checkoutShipping(tc.subtotal, tc.method)
			if err != nil || got != tc.want {
				t.Fatalf("shipping = %v, %v; want %v", got, err, tc.want)
			}
		})
	}
	if _, err := checkoutShipping(160, "unknown"); err == nil {
		t.Fatal("unknown delivery method was accepted")
	}
}
