"""Export the single-threaded browser build and an offline arm64 APK."""
import argparse
from pathlib import Path
import re
import shutil
import tempfile
import zipfile

from export_desktop import ROOT, ENGINE, prepare, run
from web_offline import bundle

WEB = "web_nothreads_release.zip"
ANDROID = "android_release.apk"


def preset(index, platform, template):
    if not template.is_file():
        raise FileNotFoundError(template)
    options = """variant/thread_support=false
variant/extensions_support=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=true
progressive_web_app/enabled=false
""" if platform == "Web" else """gradle_build/use_gradle_build=false
package/unique_name="com.pang1993.jingzhou"
package/signed=false
architectures/arm64-v8a=true
architectures/armeabi-v7a=false
architectures/x86=false
architectures/x86_64=false
screen/immersive_mode=true
launcher_icons/main_192x192="res://fort.png"
"""
    return f'''[preset.{index}]
name="{platform}"
platform="{platform}"
runnable=true
export_filter="all_resources"
include_filter="*.csv,*.png,*.wav,*.bin,*.gdshaderinc,*.txt"
exclude_filter="fort.svg"
script_export_mode=2

[preset.{index}.options]
custom_template/release="{template.as_posix()}"
{options}
'''


def android(source, dest, args, name):
    tools = args.tools.resolve()
    raw = source.parent / "unsigned.apk"
    aligned = source.parent / "aligned.apk"
    signed = source.parent / (name + "-Android-arm64.apk")
    run(ENGINE, "--headless", "--export-release", "Android", raw, cwd=source)
    run(tools / "zipalign", "-P", "16", "4", raw, aligned)
    run(tools / "apksigner", "sign", "--ks", args.keystore.resolve(), "--ks-pass",
        "file:" + str(args.password_file.resolve()), "--out", signed, aligned)
    run(tools / "zipalign", "-c", "-P", "16", "4", signed)
    run(tools / "apksigner", "verify", "--verbose", signed)
    signed.replace(dest / signed.name)


def web(source, dest, name):
    directory = dest / (name + "-Web")
    directory.mkdir(exist_ok=True)
    temp = source.parent / "site"
    temp.mkdir()
    run(ENGINE, "--headless", "--export-release", "Web", temp / "index.html", cwd=source)
    html = temp / "index.html"
    page = html.read_text().replace('lang="en"', 'lang="zh-CN"')
    style = (ROOT / "tools/web_head.html").read_text()
    html.write_text(page.replace("</head>", style + "\n</head>"))
    for file in ("Godot-Notices.txt", "Map-Attribution.txt", "OFL.txt"):
        shutil.copy2(source / file, temp)
    with zipfile.ZipFile(dest / (directory.name + ".zip"), "w", zipfile.ZIP_DEFLATED) as archive:
        for file in temp.iterdir():
            archive.write(file, file.name)
            file.replace(directory / file.name)
    bundle(directory, dest / (name + "-Offline.html"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--templates", type=Path, required=True)
    parser.add_argument("--font", type=Path, required=True)
    parser.add_argument("--license", type=Path, required=True)
    parser.add_argument("--tools", type=Path)
    parser.add_argument("--keystore", type=Path)
    parser.add_argument("--password-file", type=Path)
    parser.add_argument("--version-code", type=int, default=2408)
    args = parser.parse_args()
    if args.tools and not (args.keystore and args.password_file):
        parser.error("APK requires --keystore and --password-file")
    templates = args.templates.resolve()
    dest = ROOT / "build/releases"
    dest.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT / "build", prefix="portable-") as tmp:
        source = Path(tmp) / "game"
        source.mkdir()
        prepare(source)
        shutil.copy2(args.font, source / "art/han.ttf")
        shutil.copy2(args.license, source / "OFL.txt")
        shutil.copy2(ROOT / "gorge/SOURCES.md", source / "Map-Attribution.txt")
        project = source / "project.godot"
        cfg = project.read_text().replace("[application]", '''[application]
config/icon="res://fort.png"
boot_splash/show_image=false
config/quit_on_go_back=false''')
        cfg = cfg.replace("[display]", """[display]
window/handheld/orientation=0
window/handheld/immersive_mode=true
window/dpi/allow_hidpi=false""")
        project.write_text(cfg)
        version = re.search('config/version="([^"]+)"', cfg)[1]
        name = "Jingzhou-v" + version
        presets = preset(0, "Web", templates / WEB)
        if args.tools:
            presets += preset(1, "Android", templates / ANDROID)
            presets += f'version/code={args.version_code}\nversion/name="{version}"\n'
        (source / "export_presets.cfg").write_text(presets)
        run(ENGINE, "--headless", "--import", cwd=source)
        web(source, dest, name)
        if args.tools:
            android(source, dest, args, name)


if __name__ == "__main__":
    main()
