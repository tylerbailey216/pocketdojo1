"""Build the same Godot project for local preview and GitHub Pages."""
import argparse
import io
import json
import os
from pathlib import Path
import subprocess
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.7"
parser = argparse.ArgumentParser()
parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
args = parser.parse_args()
cache = ROOT / ".cache"
templates = cache / "templates"
templates.mkdir(parents=True, exist_ok=True)
web_template = templates / "web_nothreads_release.zip"
if not web_template.exists():
    print("Downloading official Godot web export template...", flush=True)
    class RemoteArchive(io.RawIOBase):
        """Read just the web member of the large multi-platform ZIP over HTTP."""
        def __init__(self, url):
            self.url = url
            with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as response:
                self.length = int(response.headers["Content-Length"])
            self.position = 0

        def seek(self, offset, whence=0):
            self.position = offset if whence == 0 else self.position + offset if whence == 1 else self.length + offset
            return self.position

        def tell(self):
            return self.position

        def read(self, size=-1):
            size = min(size if size >= 0 else self.length, self.length - self.position)
            if size <= 0:
                return b""
            request = urllib.request.Request(self.url, headers={"Range": f"bytes={self.position}-{self.position + size - 1}"})
            with urllib.request.urlopen(request) as response:
                if response.status != 206:
                    raise RuntimeError("Template host must support HTTP range requests")
                data = response.read()
            self.position += len(data)
            return data

    archive = RemoteArchive(f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable/Godot_v{VERSION}-stable_export_templates.tpz")
    with zipfile.ZipFile(archive) as source:
        web_template.write_bytes(source.read("templates/web_nothreads_release.zip"))

output = ROOT / "build" / "web"
output.mkdir(parents=True, exist_ok=True)
sha = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
# Godot derives JS, WASM and PCK URLs from the export basename. A unique
# basename prevents a cached resource from a previous release being reused.
release_name = "game-" + sha
for folder in [ROOT / "build", ROOT / "node_modules", ROOT / "test-results"]:
    if folder.exists():
        (folder / ".gdignore").touch()
def run(*arguments):
    subprocess.run([args.godot, "--headless", "--path", str(ROOT), *arguments], cwd=ROOT, check=True)

run("--editor", "--import", "--quit")
run("--script", "tools/playability_check.gd")
# Use a temporary preset so local template paths never enter tracked configuration.
preset = ROOT / "export_presets.cfg"
original = preset.read_text(encoding="utf-8")
try:
    preset.write_text(original + '\ncustom_template/release="' + web_template.as_posix() + '"\n', encoding="utf-8")
    run("--export-release", "Web", str(output / (release_name + ".html")))
finally:
    preset.write_text(original, encoding="utf-8")

html_path = output / (release_name + ".html")
html = html_path.read_text(encoding="utf-8")
storage = '''<script>
// Keep the small profile/checkpoint atomic across an immediate refresh while
// Godot's userfs is asynchronously committing to IndexedDB.
window.PocketDojoStorage = {
  read() { try { return localStorage.getItem('pocket-dojo.profile.v1') || ''; } catch (_) { return ''; } },
  write(text) { try { localStorage.setItem('pocket-dojo.profile.v1', text); return true; } catch (_) { return false; } }
};
</script>'''
html = html.replace('<head>', '<head>\n' + storage)
badge = ('<span id="build-version" data-commit="' + sha + '" '
         'style="position:fixed;right:5px;bottom:2px;z-index:10;'
         'font:10px monospace;color:#c9c0d9;pointer-events:none;'
         'background:#171020b0;padding:2px 4px">Build ' + sha[:7] + '</span>')
(output / "index.html").write_text(html.replace('</body>', badge + '\n</body>'), encoding="utf-8")
html_path.unlink()
# Remove previous generated releases only; retain unrelated files/directories.
for path in output.iterdir():
    if path.is_file() and path.name.startswith(('game-', 'index.')):
        if path.name != 'index.html' and not path.name.startswith(release_name + '.'):
            path.unlink()
(output / "version.json").write_text(json.dumps({"commit": sha, "godot": VERSION}) + "\n", encoding="utf-8")
(output / ".nojekyll").touch()
print(f"Web build ready: {output} (source {sha})")
