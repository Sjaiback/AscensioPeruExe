package main

import (
	"net/url"
	"strings"
	"testing"
)

func TestWorkerPermissionValidation(t *testing.T) {
	for _, tc := range []struct {
		key, value string
		valid      bool
	}{
		{"motivo", "", true}, {"tipo_permiso", "SALUD", true}, {"estado", "APROBADO", true},
		{"tipo_permiso", "INVALIDO", false}, {"estado", "INVALIDO", false},
		{"fecha_inicio", "2026-02-30T09:00", false}, {"fecha_fin", "", false},
		{"fecha_fin", "2026-10-08T09:00", false}, {"fecha_fin", "2026-10-08T08:00", false},
		{"motivo", strings.Repeat("á", 1001), false},
	} {
		t.Run(tc.key+"="+tc.value, func(t *testing.T) {
			f := url.Values{"tipo_permiso": {"PERSONAL"}, "estado": {"SOLICITADO"}, "fecha_inicio": {"2026-10-08T09:00"}, "fecha_fin": {"2026-10-08T11:00"}}
			f.Set(tc.key, tc.value)
			if err := validateWorkerPermission(f); (err == nil) != tc.valid {
				t.Fatalf("valid=%v error=%v", tc.valid, err)
			}
		})
	}
}
