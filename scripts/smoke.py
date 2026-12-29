"""Run deterministic QC scenarios in a temporary QuakeSpasm server."""
from pathlib import Path
from struct import pack
import subprocess
import tempfile


def test_map():
    """Construct a BSP29 floor for collision tests. Nothing here is rendered."""
    entities = [
        ("worldspawn", ""),
        ("info_player_start", '"origin" "-256 0 24"'),
        ("monster_army", '"origin" "0 0 24"'),
        ("item_key1", '"origin" "0 52 24"'),
        ("monster_ogre", '"origin" "400 0 24"'),
        ("monster_army", '"origin" "650 0 24"\n"targetname" "guard"'),
        ("monster_army", '"origin" "1200 0 24"\n"targetname" "reserve"'),
        ("info_teleport_destination", '"origin" "1600 0 0"\n"targetname" "arrival"'),
        ("gr_test", ""),
    ]
    lumps = [b""] * 15
    text = "".join(f'{{\n"classname" "{name}"\n{extra}\n}}\n' for name, extra in entities)
    lumps[0] = text.encode("ascii") + b"\0"
    # Floor at z=0 for points and z=24 for both monster collision hulls.
    lumps[1] = b"".join(pack("<4fi", 0, 0, 1, z, 2) for z in (0, 24))
    bounds = (-4096, -4096, -4096, 4096, 4096, 4096)
    lumps[5] = pack("<i10h", 0, -2, -1, *bounds, 0, 0)
    lumps[9] = pack("<i2h", 1, -1, -2)
    lumps[10] = b"".join(pack("<ii8h4s", c, -1, *bounds, 0, 0, b"") for c in (-2, -1))
    lumps[14] = pack("<9f7i", *bounds, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
    data = bytearray()
    header = bytearray(pack("<i", 29))
    for chunk in lumps:
        header.extend(pack("<ii", 124 + len(data), len(chunk)))
        data.extend(chunk)
        data.extend(b"\0" * (-len(data) % 4))
    return header + data


def smoke(root, quake_dir, compile_game, binary, engine_args):
    with tempfile.TemporaryDirectory(prefix="gibrush-") as tmp:
        base = Path(tmp)
        (base / "id1").symlink_to(quake_dir / "id1", target_is_directory=True)
        game = base / "grtest"
        compile_game(game, root / "tests/scenarios.qc")
        (game / "maps").mkdir()
        (game / "maps/grtest.bsp").write_bytes(test_map())
        # Two inactive slots keep physics running on a dedicated server.
        # Disable listening immediately and explicitly select solo QC rules.
        args = engine_args(binary, base, game.name)
        args += ["-dedicated", "2", "-port", "0"]
        for count in (0, 1, 4, 6):
            (game / "autoexec.cfg").write_text(
                "listen 0\ndeveloper 1\ndeathmatch 0\ncoop 0\n"
                f"temp1 {count}\nmap grtest\n"
            )
            try:
                run = subprocess.run(args, cwd=base, stdin=subprocess.DEVNULL,
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                     timeout=20)
            except subprocess.TimeoutExpired as exc:
                raise SystemExit("Test timed out. Check QuakeSpasm and id1 installation.") from exc
            log = run.stdout.decode(errors="replace")
            if run.returncode or "GR TEST PASS" not in log:
                raise SystemExit(log + f"\nFailed with PACK={count}")
            print(f"PACK={count} passed", flush=True)
