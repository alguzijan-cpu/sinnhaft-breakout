import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def find_assembler() -> Path:
    configured = os.environ.get("TASS64")
    if configured:
        assembler = Path(configured).expanduser()
        if assembler.is_file():
            return assembler
        raise FileNotFoundError(f"TASS64 points to a missing file: {assembler}")

    for command in ("64tass", "64tass.exe"):
        assembler = shutil.which(command)
        if assembler:
            return Path(assembler)

    local_app_data = os.environ.get("LOCALAPPDATA")
    if local_app_data:
        assembler = Path(local_app_data) / "Programs" / "64tass" / "64tass.exe"
        if assembler.is_file():
            return assembler

    raise FileNotFoundError(
        "64tass was not found. Add it to PATH, set TASS64, or install it under "
        "%LOCALAPPDATA%\\Programs\\64tass."
    )


def build_prg(source_path: Path, output_path: Path, assembler: Path) -> None:
    with tempfile.TemporaryDirectory(prefix="sinnhaltig-breakout-") as temporary_dir:
        assembled_path = Path(temporary_dir) / "game.prg"
        subprocess.run(
            [str(assembler), "-a", "-B", "-o", str(assembled_path), str(source_path)],
            cwd=source_path.parent,
            check=True,
        )
        program = assembled_path.read_bytes()

    expected_load_address = b"\x01\x08"
    expected_basic_stub = b"\x0b\x08\x0a\x00\x9e2061\x00\x00\x00"
    if not program.startswith(expected_load_address):
        raise ValueError("64tass output does not have the expected $0801 PRG load address.")
    if program[2:14] != expected_basic_stub:
        raise ValueError("The PRG does not contain the expected BASIC SYS 2061 startup stub.")

    assembled_size = len(program) - len(expected_load_address)
    if 0x0801 + assembled_size > 0x3000:
        raise ValueError("The assembled game overlaps the custom character set at $3000.")

    output_path.write_bytes(program)
    print(f"Built {output_path.name}: {len(program)} bytes (6502 assembly + BASIC SYS stub)")


def main() -> None:
    project_dir = Path(__file__).resolve().parent.parent
    source_path = project_dir / "game.asm"
    output_path = project_dir / "SINNHALTIG.PRG"
    legacy_output_path = project_dir / "sinnhaltig-breakout.prg"
    build_prg(source_path, output_path, find_assembler())
    # Keep the previous URL available while browsers may still cache the old game.js.
    shutil.copyfile(output_path, legacy_output_path)


if __name__ == "__main__":
    main()
