package locate

import (
	"regexp"
	"strings"
)

var countryRe = regexp.MustCompile(`^[A-Z]{2}$`)

// Enabled returns the visitor's ISO country code from the request, honoring
// Cloudflare / reverse proxy headers and an optional ?country= override. It
// mirrors PHP helpers::visitor_country().
func VisitorCountry(cfCountry, xCountry, queryCountry string, allowOverride bool) string {
	candidates := []string{cfCountry, xCountry}
	if allowOverride {
		candidates = append(candidates, queryCountry)
	}
	for _, c := range candidates {
		c = strings.ToUpper(strings.TrimSpace(c))
		if len(c) >= 2 && countryRe.MatchString(c[:2]) {
			return c[:2]
		}
	}
	return "PE"
}

func IsInternational(country string) bool {
	return country != "PE"
}

// LocaleForCountry maps a country code to a supported locale, defaulting to en.
func LocaleForCountry(country string) string {
	country = strings.ToUpper(country)
	locales := map[string][]string{
		"es": {"PE", "ES", "MX", "CO", "CL", "AR", "EC", "BO", "PY", "UY", "VE", "CR", "PA", "GT", "HN", "SV", "NI", "DO", "CU", "PR"},
		"pt": {"BR", "PT", "AO", "MZ", "CV", "GW", "ST", "TL"},
		"fr": {"FR", "BE", "LU", "MC", "SN", "CI", "CM", "ML", "BF", "NE", "TG", "BJ", "GA", "CG", "CD", "MG", "HT", "GN", "DJ", "RW", "BI"},
		"de": {"DE", "AT", "CH", "LI"},
	}
	for locale, countries := range locales {
		for _, c := range countries {
			if c == country {
				return locale
			}
		}
	}
	return "en"
}

func IsCountryEnabled(country string, enabled []string) bool {
	country = strings.ToUpper(country)
	for _, c := range enabled {
		if c == country {
			return true
		}
	}
	return false
}
