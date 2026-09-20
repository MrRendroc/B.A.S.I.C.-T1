#!/usr/bin/env python3
"""
extract_char_bits.py — Commodore 64 Character ROM 8x8 Bit Extractor & Visualizer
Used for designing PETSCII graphics ramps, oscilloscope bars, and gradient glyphs for B.A.S.I.C.-T1.

Features:
- Decodes 8-byte character matrices into 8x8 visual grids ('.' and '#').
- Calculates fill percentage (bits set / 64) and scanline activation.
- Handles normal (0-127) and reverse-video (128-255) screen codes.
- Generates Markdown tables for Obsidian documentation.
"""

import sys
from typing import Dict, List, Tuple

# Built-in 8-byte bitmap definitions for standard C64 graphics glyphs (Screen Codes 96-127)
# Each character is defined by 8 bytes (one per scanline, top to bottom, MSB left to LSB right)
C64_UPPER_GFX_ROMS: Dict[int, List[int]] = {
    # 32: Space
    32:  [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    # 46: Period '.'
    46:  [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x18],
    # 58: Colon ':'
    58:  [0x00, 0x18, 0x18, 0x00, 0x00, 0x18, 0x18, 0x00],
    # 64: Horizontal Center Line (PETSCII 192 / Screen Code 64)
    64:  [0x00, 0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00],
    # 97: Left Half Solid (Screen Code 97)
    97:  [0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0],
    # 98: Lower Half Solid (Screen Code 98 / PETSCII 226) - 4/8 height
    98:  [0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF, 0xFF],
    # 99: Upper 1/8 scanline (Screen Code 99 / PETSCII 227)
    99:  [0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    # 100: Lower 1/8 scanline (Screen Code 100 / PETSCII 164) - 1/8 height
    100: [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF],
    # 101: Lower 1/4 scanline (Screen Code 101)
    101: [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF],
    # 102: Fine Checkerboard 50% dither (Screen Code 102)
    102: [0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55],
    # 108: Lower-Left Quadrant 4x4 (Screen Code 108)
    108: [0x00, 0x00, 0x00, 0x00, 0xF0, 0xF0, 0xF0, 0xF0],
    # 111: Lower 2/8 (1/4) scanlines (Screen Code 111 / PETSCII 175) - 2/8 height
    111: [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF],
    # 114: Checkerboard variant / hash
    114: [0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA],
    # 119: Upper 1/4 scanline (Screen Code 119 / PETSCII 183)
    119: [0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    # 120: Upper 3/8 scanline (Screen Code 120 / PETSCII 184)
    120: [0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00],
    # 121: Lower 3/8 scanlines (Screen Code 121 / PETSCII 185) - 3/8 height
    121: [0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF],
    # 127: Reverse Slash / cross block
    127: [0x80, 0x40, 0x20, 0x10, 0x08, 0x04, 0x02, 0x01],
}

def get_char_bytes(screen_code: int) -> List[int]:
    """Returns the 8 byte scanlines for a given screen code (0-255), handling reverse video."""
    is_reversed = (screen_code >= 128)
    base_code = screen_code - 128 if is_reversed else screen_code

    if base_code in C64_UPPER_GFX_ROMS:
        raw_bytes = C64_UPPER_GFX_ROMS[base_code]
    elif base_code == 32 or base_code == 0:
        raw_bytes = [0x00] * 8
    else:
        # Fallback default empty
        raw_bytes = [0x00] * 8

    if is_reversed:
        # Invert all bits (XOR with 0xFF)
        return [b ^ 0xFF for b in raw_bytes]
    return raw_bytes

def render_8x8_ascii(scanlines: List[int], on_char: str = "#", off_char: str = ".") -> List[str]:
    """Renders the 8 scanlines into an 8-line list of strings."""
    grid = []
    for byte in scanlines:
        row_str = "".join(on_char if (byte & (1 << (7 - bit))) else off_char for bit in range(8))
        grid.append(row_str)
    return grid

def calculate_fill(scanlines: List[int]) -> Tuple[int, float]:
    """Calculates total bits set and fill percentage out of 64 pixels."""
    total_bits = sum(bin(b).count("1") for b in scanlines)
    pct = (total_bits / 64.0) * 100.0
    return total_bits, pct

def format_markdown_cell(grid: List[str]) -> str:
    """Formats the 8x8 ASCII lines into a single markdown table cell with <br> breaks."""
    return "<br>".join(f"`{row}`" for row in grid)

def display_character(code: int, name: str = ""):
    """Prints a terminal-friendly view of an 8x8 character."""
    scanlines = get_char_bytes(code)
    bits_set, pct = calculate_fill(scanlines)
    grid = render_8x8_ascii(scanlines)
    hex_str = ", ".join(f"0x{b:02X}" for b in scanlines)

    print(f"--- Screen Code {code:3d} ({name}) ---")
    print(f"Bytes: [{hex_str}] | Fill: {bits_set}/64 ({pct:.1f}%)")
    for row in grid:
        print(f"  {row}")
    print()

def print_oscilloscope_palette_table():
    """Generates the Markdown table used in notes.md for the 8-level Oscilloscope palette."""
    palette = [
        (0, 100, "164", "Green (5)", "1/8 height (Lower 1/8)"),
        (1, 111, "175", "Green (5)", "2/8 height (Lower 2/8)"),
        (2, 121, "185", "Light Green (13)", "3/8 height (Lower 3/8)"),
        (3, 98,  "226", "Yellow (7)", "4/8 height (Lower Half)"),
        (4, 248, "Rev 184", "Yellow (7)", "5/8 height (Inv Upper 3/8)"),
        (5, 247, "Rev 183", "Orange (8)", "6/8 height (Inv Upper 1/4)"),
        (6, 227, "Rev 227", "Orange (8)", "7/8 height (Inv Upper 1/8)"),
        (7, 160, "Rev Space", "Red (2)", "8/8 height (Solid Block)"),
    ]

    print("| Level ($K$) | Fill % | Scanlines | Screen Code `OB(K)` | PETSCII | Color `OC(K)` | Visual Pattern (8x8) |")
    print("| :---: | :---: | :---: | :---: | :---: | :---: | :--- |")

    for level, code, petscii, color, desc in palette:
        scanlines = get_char_bytes(code)
        _, pct = calculate_fill(scanlines)
        grid = render_8x8_ascii(scanlines)
        md_grid = "<br>".join(f"`{r}`" for r in grid)
        print(f"| **{level}** | **{pct:.1f}%** | **{level+1}/8** | **`{code}`** | `{petscii}` | **{color}** | {md_grid} |")

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--table":
        print_oscilloscope_palette_table()
    elif len(sys.argv) > 1:
        for arg in sys.argv[1:]:
            try:
                c = int(arg)
                display_character(c, f"Code {c}")
            except ValueError:
                print(f"Invalid code: {arg}")
    else:
        print("=== C64 8x8 Character Bit Extractor ===")
        print("Displaying standard oscilloscope vertical bar ramp:\n")
        bar_codes = [100, 111, 121, 98, 248, 247, 227, 160]
        for idx, code in enumerate(bar_codes):
            display_character(code, f"Bar Level {idx}: {idx+1}/8 height")
        print("To generate the full Markdown table, run: python extract_char_bits.py --table")
