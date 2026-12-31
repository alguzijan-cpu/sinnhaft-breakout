from pathlib import Path
import struct


# Reihenfolge wie im ROM, Token ab 0x80
KEYWORDS = """END FOR NEXT DATA INPUT# INPUT DIM READ LET GOTO RUN IF RESTORE
GOSUB RETURN REM STOP ON WAIT LOAD SAVE VERIFY DEF POKE PRINT# PRINT CONT LIST
CLR CMD SYS OPEN CLOSE GET NEW TAB( TO FN SPC( THEN NOT STEP + - * / ^ AND OR
> = < SGN INT ABS USR FRE POS SQR RND LOG EXP COS SIN TAN ATN PEEK LEN STR$ VAL
ASC CHR$ LEFT$ RIGHT$ MID$ GO""".split()


def tokenize(source: str) -> bytes:
    text = source.upper()
    output = bytearray()
    quoted = rem = data = False
    position = 0
    while position < len(text):
        character = text[position]
        if character == '"':
            quoted = not quoted
        elif character == ":" and not quoted:
            data = False
        if not (quoted or rem or data):
            for token, keyword in enumerate(KEYWORDS, start=0x80):
                if text.startswith(keyword, position):
                    output.append(token)
                    position += len(keyword)
                    rem = keyword == "REM"
                    data = keyword == "DATA"
                    break
            else:
                output.append(ord(character))
                position += 1
            continue
        output.append(ord(character))
        position += 1
    return bytes(output)
def build_program(lines: list[str]) -> bytes:
    records = []
    for source_line in lines:
        line_number, source = source_line.split(maxsplit=1)
        records.append((int(line_number), tokenize(source)))

    address = 0x0801
    program = bytearray()
    for line_number, source in records:
        record_size = 2 + 2 + len(source) + 1
        next_address = address + record_size
        program.extend(struct.pack("<HH", next_address, line_number))
        program.extend(source)
        program.append(0)
        address = next_address
    program.extend(b"\x00\x00")
    return b"\x01\x08" + program


def main() -> None:
    project_dir = Path(__file__).resolve().parent.parent
    source_path = project_dir / "game.bas"
    output_path = project_dir / "sinnhaltig-breakout.prg"
    lines = [line.strip() for line in source_path.read_text(encoding="ascii").splitlines() if line.strip()]
    output_path.write_bytes(build_program(lines))
    print(f"Built {output_path.name}: {output_path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
