package handlers

import (
	"regexp"
	"strings"
)

var invalidSlugRe = regexp.MustCompile(`[^a-z0-9-]`)

func cleanSlug(v string) string {
	return invalidSlugRe.ReplaceAllString(strings.ToLower(strings.TrimSpace(v)), "")
}