# Display Notes
## Heatmaps
Here is how heatmaps are used across the other components of the transformer:

---

### 1. Weight Matrices (`WR` and `WV`) — 2D Heatmap
* **What it shows:** The raw neural connection strengths inside the $C000 block.
* **Visual meaning:** 
  * **Dim / Grey:** Weights near the zero-point ($127$) — inactive or neutral.
  * **Bright Green / White:** Strong positive weights ($>127$).
  * **Red / Reverse Purple:** Strong negative weights ($<127$).
* **Diagnostic value:** Instantly tells you if weights are exploding (pegged at 255/0) or dying out.
* **Note:** WR is partially redundant; use AM instead
---

### 2. Intermediate Vectors (`VV`, `IN`, `PE`) — 1D Heatmap Ribbon
* **What it shows:** The magnitude of tokens and projected values as a horizontal color bar.
* **Visual meaning:** You can see how raw token magnitudes propagate forward into the Value Projections.

---

### 3. Error Signals & Gradients (`ES`, `EV`, `DW`) — "Pain" Heatmap
* **What it shows:** Backpropagation loss per token position.
* **Visual meaning:** 
  * **Bright / Glowing:** High error (where the network is still confused).
  * **Dark / Black:** Low error (where the position is already solved and accurate).
* **Note:** ES is redundant.  EV is ES projected back through AM.  Use EV.
---

### In Summary:
* **Attention Matrix (`AM`):** Shows *where the model is looking* (Routing).
* **Weights (`WR`/`WV`):** Shows *what the model has memorized* (Memory).
* **Errors (`ES`):** Shows *where the model is making mistakes* (Loss).

Any 2D matrix or 1D array in the network can be rendered as a heatmap instead of raw numbers!

## Data
In backpropagation on an 8-bit machine, screen estate (40 columns) and execution speed are at a premium, but knowing whether WOPR is **learning**, **stalling**, or **exploding** is pure gold.

Here are the most revealing values in **Module 7000**, ranked from highest diagnostic value to nice-to-have:

---

### 1. The Weight Nudges: `DW` and `DV` (Highest Value)
These tell you the actual **step sizes** being applied to the weights:
* **Why it matters:** 
  * If `DW` or `DV` are constantly `0.000...`, your learning rate `LR` or scaling factors (`SV`, `S2`) are choking the gradient (vanishing gradient / weights won't move).
  * If `DW` or `DV` are constantly hitting `15` or `-15`, your gradient clipping (`RG = 1`) is constantly firing because gradients are exploding.
* **How to display compactly:**
  Show the max gradient or average step per step/epoch, or display a mini 4-step row:
  ```basic
  PRINT "ROUTING NUDGES: ";
  PRINT LEFT$(STR$(DW), 4); " ";
  ```

---

### 2. The Routed Value Error: `EV(J)`
Right at line 445:
```basic
445: E = EV(J)
```
* **Why it matters:** 
  In the forward pass, Attention blended the values into the output. In 7000, `EV(J)` is the backpropagated error assigned specifically to token $J$'s Value projection ($\sum_I AM(I,J) \cdot ES(I)$).
* If `EV(J)` is near zero for all $J$, the value matrix $W_V$ will stop learning completely.
* Displaying `EV` shows you which tokens are taking the blame for the mistake.

---

### 3. Saturated / Clamped Weights (`W = 0` or `W = 255`)
In lines 468–469 and 485–486:
```basic
IF W < 0 THEN W = 0
IF W > 255 THEN W = 255
```
* **Why it matters:** 
  Because weights are stored as `0–255` bytes where `127` is zero, if weights slam against the wall (`0` or `255`), the neuron is dead / saturated (analogous to dying ReLU).
* **Cool 80s Display Idea:**
  A saturation counter or flag (e.g. `SAT: 0/32`), or printing an asterisk `*` or turning the character red if a weight hits 0 or 255.

---

### 4. Direct Visual Feedback of $W_R$ or $W_V$ Delta (The "Live Nudge Heatmap")
Since you already have `_WEIGHT_COLOR` (lines 538–543) and PETSCII characters:
* Instead of printing numbers, printing PETSCII shade characters (`CHR$(161)` to `CHR$(166)`) or colored dots right as they update lets you watch the $4 \times 4$ Routing Matrix morph toward that target **diagonal pattern** in real time!

---

### Recommended Minimal Display for Module 7000:
To keep your 40-column screen tight and readable without scrolling:

```
GRAD DV: [-0.3, +0.1, -0.4, +0.2]
GRAD DW: [+1.2, -0.8, +0.0, +1.1]
```
Or simply a summary line under Loss:
```basic
PRINT "{cyan}MAX NUDGE - WR:"; LEFT$(STR$(MDW),4); " WV:"; LEFT$(STR$(MDV),4)
```
Where `MDW = MAX(ABS(DW))` across the loop. That immediately tells you if the network is alive and kicking!

## TBD
AM : heatmap
WR : redundant
WV : already displayed
ES: already displayed
EV: redundant
DW, DV : matrices, TBD

## PETSCII SHADES
Searched web: ""c64" screen codes petscii graphic characters blocks shading"
Searched web: ""c64 os" screen codes character set table 0 to 127"
Searched web: ""screen code" 96 to 127 c64 uppercase graphics "horizontal" OR "checkerboard" OR "quadrant""
Searched web: ""c64" petscii "horizontal line" or "bar graph" characters"
Searched web: ""screen code" "96" "97" "98" "102" "108" "127" c64"
Searched web: ""screen code" 64 65 66 67 95 c64 graphics"
Searched web: "c64 "screen code" "checkerboard" OR "hash" OR "horizontal line""

Right on! A 4-level sketch is definitely too coarse for watching weights nudge with finesse. If we want WOPR to look like a high-tech NORAD diagnostic terminal, we need a **dense, progressive fill ramp**.

In PETSCII graphics mode, the 8×8 character cell gives us some truly righteous geometric options. We can build progressive density in two killer ways:

---

### Option 1: The 8-Level Pure PETSCII Geometric Density Ramp

By exploiting **Quadrant blocks (4×4 sub-pixels)**, **Checkerboard dithering**, and their **Reverse-video inverses**, we get an exact progression from 0% fill to 100% solid block:

| Level | Fill % | Visual Element | PETSCII / Character | Screen Code (POKE) |
| :---: | :---: | :--- | :--- | :---: |
| **0** | **0%** | Empty space | `" "` | `32` |
| **1** | **~6%** | Tiny center / baseline dot | `"."` | `46` |
| **2** | **~15%** | Colon / small cluster | `":"` | `58` |
| **3** | **25%** | 1-Quadrant block (4×4 px) | `CHR$(108)` (Lower-left block) | `108` |
| **4** | **50%** | Fine Checkerboard dither | `CHR$(102)` (50% halftone mesh) | `114` |
| **5** | **50%** | Half solid block | `CHR$(97)` (Left half solid) | `97` |
| **6** | **75%** | 3-Quadrant block (inverse of L1) | Reverse `CHR$(108)` | `236` (`108 + 128`) |
| **7** | **~90%** | Solid block with dot missing | Reverse `":"` or `"."` | `186` (`58 + 128`) |
| **8** | **100%** | Solid filled block | `CHR$(160)` (Reverse space) | `160` |

#### How to build it as a lookup string in BASIC:
```basic
REM 8-LEVEL DENSITY STRING (EMPTY TO SOLID)
DS$ = " .:" + CHR$(108) + CHR$(102) + CHR$(97) + CHR$(236) + CHR$(160)

REM FOR ANY WEIGHT WT (0 TO 255):
LV = INT(PEEK(WV + I) / 32) + 1  : REM MAPS 0-255 INTO 1-8
PRINT MID$(DS$, LV, 1);
```

Or via direct **Screen RAM POKEs** (zero string overhead):
```basic
REM READ TABLE FROM DATA:
DIM SH(7)
FOR I = 0 TO 7 : READ SH(I) : NEXT I
DATA 32, 46, 58, 108, 114, 97, 236, 160

REM POKE DIRECTLY INTO SCREEN MEMORY:
LV = INT(PEEK(WV + I) / 32)
POKE SA + I, SH(LV)
```

---

### Option 2: The 16-Level Sub-Block & Scanline Ramp

If 8 levels isn't enough granularity, PETSCII has horizontal scanlines, crossbars, and fine quarter-elements:

```basic
REM 16-LEVEL PROGRESSIVE PETSCII RAMP:
REM 0% -> 100% USING DOTS, LINES, CROSSES, DITHERS, QUADS, HALVES, & BLOCKS
DS$ = " "                               : REM  0: 0% Empty
DS$ = DS$ + "."                         : REM  1: Single dot
DS$ = DS$ + ":"                         : REM  2: Two dots
DS$ = DS$ + CHR$(100)                   : REM  3: Bottom thin scanline
DS$ = DS$ + "-"                         : REM  4: Horizontal center line
DS$ = DS$ + "+"                         : REM  5: Crosshair
DS$ = DS$ + CHR$(108)                   : REM  6: 1-Quadrant (25%)
DS$ = DS$ + "%"                         : REM  7: Dotted cross
DS$ = DS$ + CHR$(102)                   : REM  8: 50% Checkerboard mesh
DS$ = DS$ + CHR$(97)                    : REM  9: Half block (50%)
DS$ = DS$ + "#"                         : REM 10: Dense grid
DS$ = DS$ + CHR$(225)                   : REM 11: Reverse half block + accent
DS$ = DS$ + CHR$(236)                   : REM 12: 3-Quadrant block (75%)
DS$ = DS$ + CHR$(228)                   : REM 13: 7/8 solid fill
DS$ = DS$ + CHR$(186)                   : REM 14: Inverted colon (nearly solid)
DS$ = DS$ + CHR$(160)                   : REM 15: Solid block (100%)

REM MAP WEIGHT (0 TO 255) TO 16 LEVELS:
LV = INT(PEEK(WV + I) / 16) + 1
IF LV > 16 THEN LV = 16
PRINT MID$(DS$, LV, 1);
```

---

### Option 3: The 32-Level "Phosphor Heat" Trick (Blocks + Color RAM)

Here is where the VIC-II chip blows people away: **combine character density with Color RAM luminance**.

Even with just 8 physical block characters, if you cycle the text color across the C64 luminance scale:
* **Cold / Near Zero (`127`):** Dark Grey (`11`) + empty space or single dot `.`
* **Lukewarm:** Blue (`6`) or Purple (`4`) + 1-Quadrant `CHR$(108)`
* **Active:** Green (`5`) or Cyan (`3`) + Checkerboard `CHR$(102)`
* **Hot:** Light Blue (`14`) or Yellow (`7`) + 3-Quadrant `CHR$(236)`
* **Max Saturation (`255`):** Flashing White (`1`) + Solid Block `CHR$(160)`

Because the eye perceives both **glyph volume** and **color brightness**, this creates a pseudo-analog CRT phosphor meter that makes watching gradient backpropagation look like an arcade dream!
