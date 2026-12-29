"""Build, run and package Gib Rush. Python 3.9+, standard library only."""
import os
import plistlib
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
VERSION = os.environ["VERSION"]
QUAKE_DIR = Path(os.environ["QUAKE_DIR"]).expanduser().resolve()
SOURCE = sorted((ROOT / "src").glob("*.qc")) + [ROOT / "src/progs.src"]


SOUNDS = [ROOT / "sound/rush" / (name + ".wav") for name in (
    "multi", "ultra", "massacre", "bath", "annihilate", "rush",
    "lust", "rampage", "unstoppable",
    "return1", "return2", "laugh1", "laugh2", "beat", "breath",
)]


def install_sounds(folder):
    for source in SOUNDS:
        target = folder / source.relative_to(ROOT)
        if target.is_symlink() or target.parent.is_symlink() or (folder / "sound").is_symlink():
            raise SystemExit("Refusing to install sounds through a symlink.")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)


def executable(name):
    value = shutil.which(os.path.expanduser(name))
    if value:
        return Path(value).resolve()
    raise SystemExit(f"Executable not found or not runnable: {name}")


def compiler():
    if os.environ.get("QCC"):
        return executable(os.environ["QCC"])
    local = ROOT / ".tools/fteqcc"
    if not local.exists():
        if shutil.which("fteqcc"):
            return executable("fteqcc")
        subprocess.run(["sh", "scripts/compiler.sh"], check=True)
    return executable(str(local))


def compile_game(folder=BUILD, scenario=None):
    qcc = compiler()
    src = folder / "src"
    src.mkdir(parents=True, exist_ok=True)
    for old in src.glob("*.qc"):
        old.unlink()
    for file in SOURCE:
        shutil.copyfile(file, src / file.name)
    if scenario:
        shutil.copyfile(scenario, src / scenario.name)
        with (src / "progs.src").open("a") as manifest:
            manifest.write(f"\n{scenario.name}\n")
    dat = folder / "progs.dat"
    dat.unlink(missing_ok=True)
    log = folder / "compile.log"
    with log.open("wb") as output:
        result = subprocess.run([qcc], cwd=src, stdout=output, stderr=subprocess.STDOUT)
    report = log.read_text(errors="replace")
    if result.returncode or not dat.is_file():
        raise SystemExit(report + "\nBuild failed.")
    # Reject a stale file, a different VM target or a changed engine ABI.
    data = dat.read_bytes()
    if len(data) < 60 or struct.unpack_from("<ii", data) != (6, 5927):
        raise SystemExit("Expected standard Quake progs version 6, system CRC 5927.")
    sections = struct.unpack_from("<12i", data, 8)
    for offset, count, stride in zip(sections[::2], sections[1::2], (8, 8, 8, 36, 1, 4)):
        if offset < 0 or count < 0 or offset + stride * count > len(data):
            raise SystemExit("Invalid progs.dat section bounds.")
    for line in report.splitlines():
        if "warning" in line.lower() and line.startswith(("gr_packs.qc", "gr_effects.qc", "gibrush.qc", "scenarios.qc")):
            print(line)
    print(f"Built {dat} ({len(data):,} bytes). Compiler output in {log}", flush=True)
    install_sounds(folder)
    return dat


def engine():
    if not (QUAKE_DIR / "id1").is_dir():
        raise SystemExit(f"Missing {QUAKE_DIR}/id1. Set QUAKE_DIR to its parent in local.mk.")
    value = os.environ.get("QUAKE")
    if not value:
        choices = [folder / name for folder in (QUAKE_DIR, Path("/Applications"))
                   for name in ("QuakeSpasm-SDL2.app", "QuakeSpasm.app", "quakespasm")]
        value = next((str(p) for p in choices if p.exists()), "quakespasm")
    app = Path(value).expanduser()
    if app.suffix == ".app":
        with (app / "Contents/Info.plist").open("rb") as stream:
            binary = plistlib.load(stream)["CFBundleExecutable"]
        value = str(app / "Contents/MacOS" / binary)
    return executable(value)


def engine_args(binary, base, game):
    directory = str(base)
    # The Cocoa launcher joins argv and splits it again. Preserve spaces
    # through its second parse. A standalone engine takes a normal argv.
    if sys.platform == "darwin" and binary.parent.name == "MacOS" and " " in directory:
        directory = f'"{directory}"'
    return [str(binary), "-nolauncher", "-basedir", directory, "-game", game, "-protocol", "666"]


def video_args(play):
    if not play:
        return ["-window", "-width", "1280", "-height", "720"]
    mode = os.environ["PLAY_MODE"]
    size = re.fullmatch(r"([1-9][0-9]{2,3})x([1-9][0-9]{2,3})", os.environ["PLAY_RES"])
    if mode not in ("fullscreen", "windowed"):
        raise SystemExit("Use PLAY_MODE=fullscreen or PLAY_MODE=windowed.")
    if not size or int(size[1]) < 640 or int(size[2]) < 480:
        raise SystemExit("Use PLAY_RES=WIDTHxHEIGHT, e.g. 1920x1080 (minimum 640x480).")
    args = ["-width", size[1], "-height", size[2]]
    if mode == "fullscreen":
        # Desktop fullscreen ignores explicit dimensions on SDL2.
        args += ["-fullscreen", "-refreshrate", "60", "+vid_desktopfullscreen", "0"]
    else:
        args += ["-window"]
    return args + ["+host_maxfps", "60"]


def run(play=False):
    binary = engine()
    name, skill, pack = (os.environ[k] for k in ("MAP", "SKILL", "PACK"))
    if not re.fullmatch(r"[A-Za-z0-9_-]+", name):
        raise SystemExit("MAP must be a bare map name such as e1m1.")
    if skill not in ("0", "1", "2", "3") or pack not in tuple("0123456"):
        raise SystemExit("Use SKILL=0..3 and PACK=0..6 (0 selects the default pack).")
    video = video_args(play)
    game = QUAKE_DIR / "gibrush-dev"
    if game.is_symlink() or (game / "progs.dat").is_symlink():
        raise SystemExit("Refusing to overwrite a symlink in gibrush-dev.")
    game.mkdir(exist_ok=True)
    shutil.copyfile(BUILD / "progs.dat", game / "progs.dat")
    install_sounds(game)
    args = engine_args(binary, QUAKE_DIR, game.name)
    args += video + ["+deathmatch", "0", "+coop", "0", "+skill", skill,
                     "+temp1", pack, "+map", name]
    print(f"Starting {binary} on {name} at skill {skill}, pack {pack}.", flush=True)
    os.execv(str(binary), args)


def repo_url():
    url = os.environ.get("REPO_URL", "").strip()
    if not url and (ROOT / ".git").exists() and shutil.which("git"):
        url = subprocess.run(["git", "remote", "get-url", "origin"], text=True,
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout.strip()
    # Never publish credentials or a local checkout path in the player readme.
    match = re.fullmatch(r"(?:git@github\.com:|https://github\.com/|ssh://git@github\.com/)"
                         r"([\w.-]+/[\w.-]+)", url)
    if match:
        return "https://github.com/" + match[1].removesuffix(".git")
    if os.environ.get("REPO_URL"):
        raise SystemExit("Expected REPO_URL=https://github.com/owner/repository")
    return ""


def package(project):
    if not re.fullmatch(r"[A-Za-z0-9._-]+", VERSION):
        raise SystemExit("Invalid VERSION")
    folder = ROOT / "dist"
    folder.mkdir(exist_ok=True)
    kind = "project-" if project else ""
    archive = folder / f"gibrush-{kind}{VERSION}.zip"
    files = list(SOURCE) + SOUNDS
    if project:
        files.extend(ROOT / f for f in ("README.md", "DEVELOPMENT.md", "Makefile",
                                         "local.mk.example", ".gitignore", "readme.txt"))
        files.extend(sorted((ROOT / "scripts").glob("*.py")))
        files.append(ROOT / "scripts/compiler.sh")
        files.extend(sorted((ROOT / "tests").glob("*.qc")))
    url = "" if project else repo_url()
    with ZipFile(archive, "w", compression=ZIP_DEFLATED, compresslevel=9) as z:
        for path in files:
            z.write(path, "gibrush/" + path.relative_to(ROOT).as_posix())
        if not project:
            z.write(BUILD / "progs.dat", "gibrush/progs.dat")
            text = (ROOT / "readme.txt").read_text()
            if url:
                text = text.replace("Source included in src/.", f"Source included in src/.\nGitHub  {url}")
            text = re.sub(r"\AGIB RUSH.*", f"GIB RUSH  {VERSION}", text)
            z.writestr("gibrush/readme.txt", text)
    with ZipFile(archive) as z:
        if z.testzip():
            raise SystemExit("ZIP verification failed")
    print(f"Created {archive}")


if __name__ == "__main__":
    os.chdir(ROOT)
    command = sys.argv[1]
    if command == "build":
        compile_game()
    elif command in ("run", "play"):
        run(play=command == "play")
    elif command == "test":
        from smoke import smoke
        smoke(ROOT, QUAKE_DIR, compile_game, engine(), engine_args)
    elif command in ("snapshot", "release"):
        package(command == "snapshot")
    else:
        raise SystemExit(f"Unknown operation: {command}")
