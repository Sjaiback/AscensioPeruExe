package handlers

import (
	"os"
	"path/filepath"
	"reflect"
	"testing"
)

func TestUploadedGalleryKeepsCoverAndOnlyExistingSafeImages(t *testing.T) {
	dir := t.TempDir()
	for _, name := range []string{"cover.png", "side.png", "back.webp", "notes.txt"} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte("photo"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	manifest := `["cover.png","side.png","side.png","back.webp","missing.png","../other.png","sub/other.png","sub\\other.png","notes.txt"]`
	if err := os.WriteFile(filepath.Join(dir, "poncho.gallery.json"), []byte(manifest), 0600); err != nil {
		t.Fatal(err)
	}
	want := []string{"/assets/uploads/cover.png", "/assets/uploads/side.png", "/assets/uploads/back.webp"}
	if got := uploadedProductGallery(dir, "poncho", want[0]); !reflect.DeepEqual(got, want) {
		t.Fatalf("gallery = %v; want %v", got, want)
	}
}

func TestUploadedGalleryFallsBackWithoutValidManifest(t *testing.T) {
	dir := t.TempDir()
	cover := "/assets/uploads/cover.png"
	for _, manifest := range []string{"invalid json", `{"image":"cover.png"}`} {
		if err := os.WriteFile(filepath.Join(dir, "poncho.gallery.json"), []byte(manifest), 0600); err != nil {
			t.Fatal(err)
		}
		if got := uploadedProductGallery(dir, "poncho", cover); !reflect.DeepEqual(got, []string{cover}) {
			t.Fatalf("invalid manifest changed gallery: %v", got)
		}
	}
	for _, slug := range []string{"missing", "../poncho", "sub/poncho"} {
		if got := uploadedProductGallery(dir, slug, cover); !reflect.DeepEqual(got, []string{cover}) {
			t.Fatalf("unexpected gallery for %q: %v", slug, got)
		}
	}
}
