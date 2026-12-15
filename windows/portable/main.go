// Lanceur portable d'Everary : UN SEUL .exe, sans installation ni droits administrateur.
//
// Le zip de l'application (payload.zip, généré par le workflow de release) est embarqué dans
// ce programme. Au premier lancement (ou après une mise à jour) il est extrait dans
// %LOCALAPPDATA%\Everary-Portable\<version>, puis everary.exe est lancé. Les lancements
// suivants démarrent directement l'app, sans réextraire. Gratuit, sans dépendance externe.
package main

import (
	"archive/zip"
	"bytes"
	_ "embed"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

//go:embed payload.zip
var payload []byte

// Version injectée à la compilation : -ldflags "-X main.version=2.1.8"
var version = "dev"

func baseDir() string {
	if d := os.Getenv("LOCALAPPDATA"); d != "" {
		return filepath.Join(d, "Everary-Portable")
	}
	d, err := os.UserCacheDir()
	if err != nil {
		d = os.TempDir()
	}
	return filepath.Join(d, "Everary-Portable")
}

func extract(dest string) error {
	zr, err := zip.NewReader(bytes.NewReader(payload), int64(len(payload)))
	if err != nil {
		return err
	}
	root := filepath.Clean(dest) + string(os.PathSeparator)
	for _, f := range zr.File {
		name := strings.ReplaceAll(f.Name, "\\", "/") // zips créés par PowerShell
		target := filepath.Join(dest, filepath.FromSlash(name))
		if !strings.HasPrefix(target+string(os.PathSeparator), root) && target != filepath.Clean(dest) {
			return fmt.Errorf("chemin invalide dans l'archive : %s", f.Name)
		}
		if f.FileInfo().IsDir() || strings.HasSuffix(name, "/") {
			if err := os.MkdirAll(target, 0o755); err != nil {
				return err
			}
			continue
		}
		if err := os.MkdirAll(filepath.Dir(target), 0o755); err != nil {
			return err
		}
		rc, err := f.Open()
		if err != nil {
			return err
		}
		out, err := os.OpenFile(target, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0o755)
		if err != nil {
			rc.Close()
			return err
		}
		_, err = io.Copy(out, rc)
		rc.Close()
		if cerr := out.Close(); err == nil {
			err = cerr
		}
		if err != nil {
			return err
		}
	}
	return nil
}

func fail(msg string, err error) {
	text := msg
	if err != nil {
		text += "\n\n" + err.Error()
	}
	showError(text)
	os.Exit(1)
}

func main() {
	base := baseDir()
	appDir := filepath.Join(base, version)
	exeName := "everary.exe"
	if os.PathSeparator == '/' { // test sous Linux
		exeName = "everary"
	}
	exe := filepath.Join(appDir, exeName)
	ok := filepath.Join(appDir, ".extracted")

	if _, err := os.Stat(ok); err != nil {
		// Extraction dans un dossier temporaire puis renommage : jamais d'installation à moitié faite.
		tmp := appDir + ".tmp"
		_ = os.RemoveAll(tmp)
		if err := os.MkdirAll(tmp, 0o755); err != nil {
			fail("Impossible de créer le dossier de l'application.", err)
		}
		if err := extract(tmp); err != nil {
			_ = os.RemoveAll(tmp)
			fail("Impossible d'extraire Everary.", err)
		}
		if err := os.WriteFile(filepath.Join(tmp, ".extracted"), []byte(version), 0o644); err != nil {
			fail("Impossible de finaliser l'extraction.", err)
		}
		_ = os.RemoveAll(appDir)
		if err := os.Rename(tmp, appDir); err != nil {
			fail("Impossible de finaliser l'extraction.", err)
		}
		// Supprime les anciennes versions extraites (une app en cours d'exécution est simplement ignorée).
		if entries, err := os.ReadDir(base); err == nil {
			for _, e := range entries {
				if e.IsDir() && e.Name() != version {
					_ = os.RemoveAll(filepath.Join(base, e.Name()))
				}
			}
		}
	}

	if os.Getenv("EVERARY_PORTABLE_NOLAUNCH") != "" {
		return
	}
	cmd := exec.Command(exe, os.Args[1:]...)
	cmd.Dir = appDir
	// L'app sait ainsi qu'elle tourne en mode portable et où se trouve ce .exe (mise à jour automatique)
	if self, err := os.Executable(); err == nil {
		cmd.Env = append(os.Environ(), "EVERARY_PORTABLE_EXE="+self)
	}
	if err := cmd.Start(); err != nil {
		fail("Impossible de lancer Everary.", err)
	}
}
