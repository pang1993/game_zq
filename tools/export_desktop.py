"""Build portable desktop releases using Godot's official export templates."""
import argparse
import configparser
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ENGINE = os.environ.get("GODOT", "godot")
TEMPLATES = {"macOS": "macos.zip", "Windows Desktop": "windows_release_x86_64.exe",
             "Linux": "linux_release.x86_64"}
RAW = {".csv", ".png", ".wav", ".bin"}
GAME = "荆州风云"


def run(*args, cwd=None):
    subprocess.run(args, cwd=cwd, check=True)


def prepare(source):
    for name in ("main.gd", "main.tscn", "project.godot", "canvas.gd"):
        shutil.copy2(ROOT / name, source)
    for directory in ("art", "gorge", "jingzhou", "skirmish"):
        for file in (ROOT / directory).rglob("*"):
            if file.suffix not in RAW | {".gd", ".gdshader", ".gdshaderinc"}:
                continue
            dest = source / file.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(file, dest)
            # Raw runtime loads require original bytes. In particular our rivers
            # must not be imported by the editor as translation tables.
            if file.suffix in RAW:
                Path(str(dest) + ".import").write_text('[remap]\nimporter="keep"\n')
    project = source / "project.godot"
    project.write_text(project.read_text().replace("[rendering]", """[rendering]
textures/vram_compression/import_etc2_astc=true"""))
    shutil.copy2(ROOT / "tools/fort.svg", source)
    run(ENGINE, "--headless", "--script", ROOT / "tools/export_notices.gd", cwd=source)


def stage(source, version, templates, targets):
    prepare(source)
    presets = []
    for index, target in enumerate(targets):
        template = templates / TEMPLATES[target]
        if not template.is_file():
            raise FileNotFoundError(template)
        options = f'''[preset.{index}]
name="{target}"
platform="{target}"
runnable=true
export_filter="all_resources"
include_filter="*.png,*.wav,*.csv,*.bin,*.gdshaderinc"
exclude_filter="fort.svg,fort.png,Godot-Notices.txt"
script_export_mode=2

[preset.{index}.options]
custom_template/release="{template.as_posix()}"
application/icon="res://fort.png"
application/short_version="{version}"
application/version="{version}"
'''
        if target == "macOS":
            options += '''binary_format/architecture="universal"
application/bundle_identifier="com.pang1993.jingzhou"
application/app_category="games"
application/high_res=true
codesign/codesign=1
'''
        else:
            options += '''binary_format/architecture="x86_64"
binary_format/embed_pck=true
debug/export_console_wrapper=0
'''
            if target == "Windows Desktop":
                options += f'''application/product_name="{GAME}"
application/file_description="{GAME}"
application/file_version="{version}.0"
application/product_version="{version}.0"
'''
        presets.append(options)
    (source / "export_presets.cfg").write_text("\n".join(presets))
    run(ENGINE, "--headless", "--import", cwd=source)


def release(source, output, target, version):
    stem = f"Jingzhou-v{version}-" + {"macOS": "macOS-universal", "Linux": "Linux-x64",
                                      "Windows Desktop": "Windows-x64"}[target]
    folder = output / stem
    folder.mkdir()
    exe = folder / {"macOS": GAME + ".app", "Linux": "Jingzhou",
                    "Windows Desktop": "Jingzhou.exe"}[target]
    run(ENGINE, "--headless", "--export-release", target, exe, cwd=source)
    shutil.copy2(source / "Godot-Notices.txt", folder)
    shutil.copy2(ROOT / "gorge/SOURCES.md", folder / "Map-Attribution.txt")
    (folder / "开始游戏.txt").write_text(
        f"{GAME}   V{version}\n\n完整解压后，打开 {exe.name}。无需安装 Godot。\n"
        "标题页按 O 进入天下初展，可选天下六十四地或荆襄群雄逐鹿，N 入门，S 选战役，1 / 2 / 3 选择荆襄势力，V 试州郡政务，A 进演武。空格暂停或继续，Esc 返回。\n"
        "天下六十四地开局后按 B 打开朝堂。点州郡委任太守，在国政调整税赋、研究技艺，名将页授官、加点和赐宝。地图左上可轮换州郡和补给图层。\n"
        "地图按 O 查看天下形势，D 议和、签约或通商。城中按 R 寻访，Y 打开将册。陆战按 D 临阵指挥，可部署、单挑、分军。\n"
        "在大地图右上角打开军帐，可以手动保存进度。本版请重新开局，旧版存档保留原处。\n"
        "Linux 需要桌面环境和中文字体。\n", encoding="utf-8-sig")
    if target == "macOS":
        run("codesign", "--verify", "--strict", exe)
        archs = subprocess.check_output(["lipo", "-archs", exe / "Contents/MacOS" / GAME], text=True)
        if not {"arm64", "x86_64"}.issubset(archs.split()):
            raise RuntimeError("Expected universal binary, got " + archs)
        run("ditto", "-c", "-k", "--keepParent", folder, output / (stem + ".zip"))
    else:
        # The last four bytes are Godot's embedded pack footer.
        with exe.open("rb") as binary:
            binary.seek(-4, os.SEEK_END)
            if binary.read(4) != b"GDPC":
                raise RuntimeError("Missing embedded pack in " + str(exe))
        if target == "Linux":
            exe.chmod(0o755)
            with tarfile.open(output / (stem + ".tar.gz"), "w:gz") as archive:
                archive.add(folder, arcname=stem)
        else:
            with zipfile.ZipFile(output / (stem + ".zip"), "w", zipfile.ZIP_DEFLATED) as archive:
                for file in folder.iterdir():
                    archive.write(file, file.relative_to(output))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--templates", type=Path, required=True)
    parser.add_argument("--platform", choices=TEMPLATES, action="append")
    args = parser.parse_args()
    config = configparser.ConfigParser()
    config.read_string("[root]\n" + (ROOT / "project.godot").read_text())
    version = config["application"]["config/version"].strip('"')
    output = ROOT / "build/releases"
    output.mkdir(parents=True, exist_ok=True)
    targets = args.platform or list(TEMPLATES)
    with tempfile.TemporaryDirectory(dir=ROOT / "build", prefix="export-") as tmp:
        source = Path(tmp) / "game"
        source.mkdir()
        stage(source, version, args.templates.resolve(), targets)
        for target in targets:
            release(source, Path(tmp), target, version)
        for item in Path(tmp).iterdir():
            if not item.name.startswith("Jingzhou-v"):
                continue
            dest = output / item.name
            if dest.is_dir():
                dest.rename(output / (dest.name + "-" + source.parent.name))
            item.replace(dest)
            print(dest)


if __name__ == "__main__":
    main()
