"""Bundle a single-threaded Godot web export for direct opening in Chrome."""
import base64
import html
from pathlib import Path
import sys

BOOT = """
const assets = new Map();
function unpack(name) {
    const tag = document.getElementById(name);
    const data = tag.textContent.trim();
    const buffer = new Uint8Array((data.length / 4) * 3);
    let next = 0;
    for (let i = 0; i < data.length; i += 65536) {
        const bytes = atob(data.slice(i, i + 65536));
        for (let j = 0; j < bytes.length; j++) buffer[next++] = bytes.charCodeAt(j);
    }
    tag.remove();
    return buffer.subarray(0, next);
}
function bundledFile(file) {
    const name = file.split('/').pop();
    if (!assets.has(name)) {
        const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
        assets.set(name, new Blob([unpack(name)], { type }));
    }
    const data = assets.get(name);
    return Promise.resolve(new Response(data, { headers: {
        'Content-Type': data.type, 'Content-Length': String(data.size) } }));
}
function bundledAudio(name) {
    return 'data:text/javascript;base64,' + document.getElementById(name).textContent.trim();
}
"""


def bundle(root, dest):
    page = (root / "index.html").read_text()
    js = (root / "index.js").read_text()
    # Offline documents have no service worker scope. Only the hosted build can register one.
    js = js.replace('"serviceWorker"in navigator', '(location.protocol!=="file:"&&"serviceWorker"in navigator)')
    edits = {"return fetch(file).then": "return bundledFile(file).then"}
    payloads = ["index.wasm", "index.pck"]
    for suffix in (".audio.worklet.js", ".audio.position.worklet.js"):
        name = "index" + suffix
        payloads.append(name)
        edits["`${loadPath}" + suffix + "`"] = f"bundledAudio('{name}')"
    for before, after in edits.items():
        if js.count(before) != 1:
            raise ValueError("Unexpected loader for " + before)
        js = js.replace(before, after)
    for icon in ("index.icon.png", "index.apple-touch-icon.png", "index.png"):
        data = base64.b64encode((root / icon).read_bytes()).decode()
        page = page.replace('"' + icon + '"', '"data:image/png;base64,' + data + '"')
    header, tail = page.split('<script src="index.js"></script>')
    with dest.open("w", encoding="utf-8") as out:
        out.write(header)
        for name in payloads:
            out.write(f'<script type="application/octet-stream" id="{name}">')
            out.write(base64.b64encode((root / name).read_bytes()).decode())
            out.write("</script>\n")
        for notice in ("OFL.txt", "Godot-Notices.txt", "Map-Attribution.txt"):
            out.write("<pre hidden>" + html.escape((root / notice).read_text()) + "</pre>")
        out.write("<script>" + BOOT + js.replace("</script", r"<\/script") + "</script>")
        out.write(tail)


if __name__ == "__main__":
    bundle(Path(sys.argv[1]), Path(sys.argv[2]))
