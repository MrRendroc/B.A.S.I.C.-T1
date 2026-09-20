#!/usr/bin/env python3
"""
check_c64_rom.py — Downloads the Commodore 64 Character ROM and extracts 8x8 character bitmaps.

Features:
- Downloads authentic 4KB Character ROM (c64_us_upper.bin) from Pagetable.
- Caches locally in the scratch directory for offline use.
- Decodes 8-byte scanline matrices for screen codes 0-127 and inverted codes 128-255.
- Analyzes horizontal bars, bottom/top anchoring, and reverse-video variants.
- Renders full 8x8 ASCII grids ('#' and '.') for any character code.
"""

import os
import sys
import urllib.request
from typing import List, Optional

ROM_URL = "https://www.pagetable.com/c64ref/charset/bin/c64_us_upper.bin"
LOCAL_ROM_FILE = os.path.join(os.path.dirname(__file__), "c64_us_upper.bin")


def load_c64_rom() -> Optional[bytes]:
    """Loads C64 Character ROM from local cache or downloads from web."""
    if os.path.exists(LOCAL_ROM_FILE):
        try:
            with open(LOCAL_ROM_FILE, "rb") as f:
                data = f.read()
            if len(data) >= 2048:
                return data
        except Exception as e:
            print(f"Warning: Could not read local ROM cache: {e}")

    print(f"Downloading C64 Character ROM from {ROM_URL}...")
    try:
        with urllib.request.urlopen(ROM_URL) as resp:
            data = resp.read()
        with open(LOCAL_ROM_FILE, "wb") as f:
            f.write(data)
        print(f"Saved ROM ({len(data)} bytes) to {LOCAL_ROM_FILE}")
        return data
    except Exception as e:
        print(f"Error fetching online ROM: {e}")
        return None


def get_character_bytes(rom: bytes, screen_code: int) -> List[int]:
    """
    Returns 8 bytes (one per scanline, top to bottom) for screen code (0-255).
    Codes 128-255 are reverse video (bit-inverted / XOR 0xFF).
    """
    is_inverted = screen_code >= 128
    base_code = screen_code - 128 if is_inverted else screen_code

    offset = base_code * 8
    raw_bytes = list(rom[offset : offset + 8])

    if is_inverted:
        return [b ^ 0xFF for b in raw_bytes]
    return raw_bytes


def print_8x8(bytes_8: List[int], name: str = "", on_char: str = "#", off_char: str = "."):
    """Prints a single character as an 8x8 ASCII dot matrix with hex values."""
    print(f"--- {name} ---")
    total_bits = sum(bin(b).count("1") for b in bytes_8)
    pct = (total_bits / 64.0) * 100.0
    hex_str = ", ".join(f"0x{b:02X}" for b in bytes_8)
    print(f"Bytes: [{hex_str}] | Fill: {total_bits}/64 ({pct:.1f}%)")
    for byte in bytes_8:
        # Scan 8 bits from MSB (left) to LSB (right)
        row = "".join(on_char if (byte & (1 << (7 - bit))) else off_char for bit in range(8))
        print(f"  {row}  (0x{byte:02X})")
    print()


def analyze_horizontal_bars(rom: bytes):
    """Scans all 128 base characters for horizontal line and solid bar patterns."""
    print("=" * 80)
    print("C64 CHARACTER ROM: HORIZONTAL SCANLINE & SOLID BAR ANALYSIS")
    print("=" * 80)
    print(f"{'Code':>4} | {'Invert':>6} | {'Base Pattern (8 scanlines: 0=top, 7=bottom)':<45} | Description")
    print("-" * 80)

    for code in range(128):
        bytes_8 = rom[code * 8 : (code + 1) * 8]
        # Check if every row is either all 1s (255) or all 0s (0) (full-width horizontal bar)
        is_full_width = all(b in (0, 255) for b in bytes_8)

        if is_full_width and any(b == 255 for b in bytes_8):
            solid_rows = [i for i, b in enumerate(bytes_8) if b == 255]
            row_str = "".join("█" if b == 255 else "·" for b in bytes_8)

            desc = []
            if solid_rows == list(range(8 - len(solid_rows), 8)):
                desc.append(f"Bottom-anchored ({len(solid_rows)}/8 = {len(solid_rows)*12.5:.1f}%)")
            elif solid_rows == list(range(0, len(solid_rows))):
                desc.append(f"Top-anchored ({len(solid_rows)}/8)")
                inv_h = 8 - len(solid_rows)
                desc.append(f"-> Inverted (+128={code+128}): Bottom-anchored ({inv_h}/8 = {inv_h*12.5:.1f}%)")
            else:
                desc.append(f"Floating bar at rows {solid_rows}")
                inv_solid = [i for i, b in enumerate(bytes_8) if b == 0]
                if inv_solid == list(range(8 - len(inv_solid), 8)):
                    desc.append(f"-> Inverted (+128={code+128}): Bottom-anchored ({len(inv_solid)}/8 = {len(inv_solid)*12.5:.1f}%)")

            print(f"{code:4d} | {code+128:6d} | {row_str:<45} | {', '.join(desc)}")


def main():
    rom = load_c64_rom()
    if not rom:
        sys.exit(1)

    # If specific screen codes are requested via CLI:
    if len(sys.argv) > 1:
        for arg in sys.argv[1:]:
            try:
                code = int(arg)
                if 0 <= code <= 255:
                    scanlines = get_character_bytes(rom, code)
                    inv_note = " (Inverted / Reverse Video)" if code >= 128 else ""
                    print_8x8(scanlines, f"Screen Code {code}{inv_note}")
                else:
                    print(f"Error: Screen code {code} out of range (0-255).")
            except ValueError:
                print(f"Invalid code argument: {arg}")
        return

    # Default run: Show bar analysis table and print the 8-level oscilloscope palette
    analyze_horizontal_bars(rom)

    print("\n" + "=" * 80)
    print("8-LEVEL OSCILLOSCOPE VERTICAL BAR PALETTE (ROW 11 SWEEP)")
    print("=" * 80 + "\n")

    palette = [
        (0, 100, "1/8 height (Lower 1/8)"),
        (1, 111, "2/8 height (Lower 2/8)"),
        (2, 121, "3/8 height (Lower 3/8)"),
        (3, 98,  "4/8 height (Lower Half)"),
        (4, 248, "5/8 height (Inv Upper 3/8: Code 120 + 128)"),
        (5, 247, "6/8 height (Inv Upper 1/4: Code 119 + 128)"),
        (6, 227, "7/8 height (Inv Upper 1/8: Code 99 + 128)"),
        (7, 160, "8/8 height (Solid Block: Space 32 + 128)"),
    ]

    for level, code, desc in palette:
        scanlines = get_character_bytes(rom, code)
        print_8x8(scanlines, f"Level {level}: Screen Code {code} - {desc}")


if __name__ == "__main__":
    main()
