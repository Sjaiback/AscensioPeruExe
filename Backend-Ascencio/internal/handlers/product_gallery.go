package handlers

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strings"

	"ascencio/backend/internal/store"
)

// Optional galleries live beside the original uploads, on the persistent volume.
// Publishing a new cover keeps the remaining photographs without changing the
// existing single-image publish contract. A missing manifest keeps that contract.
func (a *App) productWithGallery(p *store.Product) apiProduct {
	product := apiProductFrom(p)
	if a.CFG == nil {
		return product
	}
	product.Gallery = uploadedProductGallery(filepath.Join(a.CFG.StaticDir, "assets", "uploads"), p.Slug, product.Image)
	return product
}

func uploadedProductGallery(directory, slug, cover string) []string {
	gallery := []string{cover}
	if !publishSlugPattern.MatchString(slug) || len(slug) > 120 {
		return gallery
	}
	manifest := filepath.Join(directory, slug+".gallery.json")
	info, err := os.Stat(manifest)
	if err != nil || !info.Mode().IsRegular() || info.Size() > 65536 {
		return gallery
	}
	data, err := os.ReadFile(manifest)
	if err != nil {
		return gallery
	}
	var files []string
	if json.Unmarshal(data, &files) != nil || len(files) > 12 {
		return gallery
	}
	seen := map[string]bool{cover: true}
	for _, file := range files {
		if file == "" || filepath.Base(file) != file || strings.ContainsAny(file, "/\\") {
			continue
		}
		switch strings.ToLower(filepath.Ext(file)) {
		case ".jpg", ".jpeg", ".png", ".webp":
		default:
			continue
		}
		info, err := os.Stat(filepath.Join(directory, file))
		if err != nil || !info.Mode().IsRegular() {
			continue
		}
		image := "/assets/uploads/" + file
		if !seen[image] {
			seen[image] = true
			gallery = append(gallery, image)
		}
	}
	return gallery
}
