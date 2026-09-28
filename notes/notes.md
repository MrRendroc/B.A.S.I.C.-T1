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
| **4** | **50%** | Fine Checkerboard dither | `CHR$(102)` (50% halftone mesh) | `102` |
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
DATA 32, 46, 58, 108, 102, 97, 236, 160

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

---

## 5-Matrix Master Dashboard Layout (Rows 4–8)
Columns 11 through 39 on rows 4–8 are available black space. All 5 matrices can be lined up side-by-side with a 3-character spacer (7-column stride):

* **Cols 1–4:** **`WR`** (Routing Weights) $\rightarrow$ Base address `M1 = 1024 + 40 * 5 + 1`
* **Cols 8–11:** **`WV`** (Value Weights) $\rightarrow$ Base address `M2 = M1 + 7`
* **Cols 15–18:** **`AM`** (Attention Map) $\rightarrow$ Base address `M3 = M1 + 14`
* **Cols 22–25:** **`DW`** (Routing Gradients) $\rightarrow$ Base address `M4 = M1 + 21`
* **Cols 29–32:** **`DV`** (Value Gradients) $\rightarrow$ Base address `M5 = M1 + 28`

Header on Row 4:
```text
  WR     WV     AM     DW     DV
```

---

## Gradient Matrices (`DW`, `DV`) vs. Weight Matrices (`WR`, `WV`)

### Design Philosophy:
* **Weights (`WR`, `WV`):** Represent **persistent state / memory** (cool tones: grey, light blue, white).
* **Gradients (`DW`, `DV`):** Represent **kinetic torque / error force**. They should blaze with dynamic activity during early epochs and **cool down to dark dormant silence as loss approaches zero**.

### The "Kinetic Flame" Palette (Recommended):
Map the absolute magnitude of the gradient ($|DW|$ or $|DV|$, clamped $0\dots15$) to warm thermal fire colors and kinetic density glyphs:

| Gradient Magnitude $\|D\|$ | C64 Color | Glyphs (Screen Code) | Meaning |
| :---: | :--- | :--- | :--- |
| **$0.0 - 0.5$** | **Dark Grey (`11`)** | Empty space `32` or dot `.` (`46`) | **Dormant / Converged** (Zero Force) |
| **$0.6 - 2.0$** | **Brown (`9`)** | Plus `+` (`43`) | Fine-tuning nudge |
| **$2.1 - 5.0$** | **Orange (`8`)** | Asterisk `*` (`42`) | Active gradient flow |
| **$5.1 - 10.0$** | **Yellow (`7`)** | Checkerboard mesh `CHR$(102)` (`114`) | Heavy correction force |
| **$10.1 - 15.0$** | **Red (`2`)** | Solid block `CHR$(160)` (`160`) | **Max Torque / Gradient Clipping wall** |

**Visual Diagnostic Effect:** When training starts, `DW` and `DV` flare up in orange, yellow, and red. As error drops to zero, the entire gradient matrix goes quiet, dark grey, and still.

### Proposed Code Implementation (`_DRAW_GRAD`):
1. In **Module 0000**, define the 16-level glyph table `GM` (Space at 0, Solid Block at 15) and color table `GH`:
   ```basic
   REM GRADIENT GLYPH AND COLOR LOOKUP TABLES (0 TO 15)
   DIM GM(15)
   FOR K = 0 TO 15 : READ GM(K) : NEXT K
   DATA 32, 100, 64, 118, 87, 81, 114, 108, 98, 97, 109, 102, 127, 236, 228, 160

   DIM GH(15)
   FOR K = 0 TO 15 : READ GH(K) : NEXT K
   DATA 11, 11, 11, 9, 9, 9, 2, 2, 8, 8, 8, 7, 7, 15, 15, 3
   ```

2. In **Module 8000**, add optimized `_DRAW_GRAD` with SQR-Compander:
   ```basic
   _DRAW_GRAD:
   P = SA + I * 40 + J
   REM GRADIENT DISPLAY USING SQR-COMPANDER (0 TO 15)
   K = INT(SQR(ABS(GR)) * 3.88) : IF K > 15 THEN K = 15
   POKE P, GM(K)
   POKE P + CA, GH(K)
   RETURN
   ```
Those 3 rows (Rows 9, 10, and 11, sitting right between the $4 \times 4$ matrices and Zone 3 at Row 12) are prime real estate on the VIC-II canvas! 

Here are the four coolest, high-diagnostic ways to turn those gap lines into pure NORAD/WOPR eye candy:

---

### Option 1: Direct Column Alignment (The 1D Vector Ribbons)
Since your matrices are each 4 columns wide separated by 2-space gaps (columns 1–4, 7–10, 13–16, 19–22, 25–28), you can put **aligned 4-character vector readouts directly underneath their respective matrices**:

```
Row  4:   WR    DW    WV    DV    AM
Rows 5-8: [4x4] [4x4] [4x4] [4x4] [4x4]
Row  9:  ----  ----  ----  ----  ----   (PETSCII thin divider: CHR$(100))
Row 10:  SAT:  MAX:   IN:   EV:  CONF:  (Label row)
Row 11:  0/16  4.2   [VV]  -.12  94%    (Live metric)
```
* **Under `WR`:** **`SAT`** (Count of saturated dead weights pegged at 0 or 255).
* **Under `DW`:** **`MDW`** (Peak absolute routing nudge: `MAX(ABS(DW))`)—shows instantly if routing is learning or frozen.
* **Under `WV`:** **`VV`** (Value projection ribbon or raw input token magnitudes).
* **Under `DV`:** **`EV`** (The Routed Error magnitude from Module 7000 line 470)—tells you which column is taking the blame.
* **Under `AM`:** **`CONF`** (Max attention weight or Softmax entropy—tells you how sharp the attention focus is).

---

### Option 2: The CRT "Oscilloscope" Loss Sparkline (Pure 80s Gold!)
Use rows 9–11 to plot a continuous **horizontal mini-history graph of Loss across the last 30 epochs** using PETSCII sub-pixel horizontal bars:
* Using screen codes `100` (bottom 1/8th line), `64` (center line), `98` (bottom half), and `160` (full block), you can create an authentic running oscilloscope / EKG line across columns 1–36.
* Watching that jagged red/orange phosphor trace curve downwards into a flat green line as WOPR learns is peak vintage aesthetic.

---

### Option 3: Attention Alignment / "Lock" Target Bar
Since the mission objective is **Circular Left Shift** (Position $i$ must attend to Key $i+1$):
* **Row 9:** A thin PETSCII divider bar (`LL$`).
* **Row 10:** An **Attention Tracking Ribbon**:
  ```
  ATTN LOCK: [ 0->1:■  1->2:■  2->3:■  3->0:■ ]
  ```
* Each token gets an indicator light:
  * Dim Grey `.` when it's looking at the wrong index.
  * Flashing Yellow `*` when it's close.
  * Solid Light Green `■` when $\text{AM}(i, i+1) > 0.50$ (target acquired!).
* When all 4 show Green, the operator knows the network has achieved **Diagonal Attention Convergence** without having to eyeball the raw matrix numbers!

---

### Option 4: Gradient Activity Meter (Nudge Speedometer)
A 2-line dual VU-meter comparing Routing Learning vs. Value Learning:
```
Row  9:  ---- PETSCII HORIZONTAL DIVIDER ----
Row 10:  DW NUDGE: [▒▒▒▒▒▒▒▒▒▒...........]  MAX: 4.8
Row 11:  DV NUDGE: [▒▒▒▒.................]  MAX: 1.2
```
* Built with 20-column horizontal progress bars (just like your epoch bar in Zone 1).
* Instantly tells you if one matrix is learning 10× faster than the other, or if learning has ground to a halt.

---

Spot on, Commander! That screenshot reveals the smoking gun: **all 16 cells of DV are pinned at Level 0 (Screen Code `100`, Color `13` Light Green)**.

---

### Why DV Collapsed into Solid Green Lines

Look at how `DV` is computed in [main.bas](file:///d:/source/repos/BASIC-T1/src/main.bas#L484):
```basic
DV = (E * X2 / SV) * LR
```
* In Module 0000, `SV = MV * 64 = 6336`, while `LR = 1000`.
* When routed error $E \approx 0.05$ and token $X_2 \approx 50$:
  $$DV = \frac{0.05 \times 50}{6336} \times 1000 \approx \mathbf{0.39}$$
* In active training, `DV` lives almost entirely in the fractional range of **`0.02` to `0.85`**!
* With a linear step of $1.0$, `INT(0.39)` truncates to **`0`**. The entire dynamic range of `DV` is getting crushed into index 0!

---

### Method 1: The SQR "Compander" (The Analog VU Meter — Recommended)

In 1980s signal processing, tape decks and audio gear used **logarithmic / square-root companders** so the needle danced actively to quiet whispers while still having headroom for peak explosions.

We can apply the square-root curve directly using the 6510's native ROM `SQR()` routine:
$$\mathbf{K = \text{INT}(\text{SQR}(\text{ABS}(GR)) \times 3.88)}$$

*(Since $\text{SQR}(15.0) \times 3.88 \approx 3.873 \times 3.88 = 15.02$, it maps $0.0 \dots 15.0$ into $0 \dots 15$, but magnifies the fractional bottom end!)*

#### How Fractional Gradients Now Map Under SQR:
* $G < 0.07 \rightarrow \mathbf{K = 0}$ (Light Green scanline: true near-zero floor)
* $G = 0.15 \rightarrow \mathbf{K = 1}$ (Center bar)
* $G = 0.30 \rightarrow \mathbf{K = 2}$ (Crosshair)
* $G = 0.50 \rightarrow \mathbf{K = 3}$ (Diamond)
* $G = 0.75 \rightarrow \mathbf{K = 4}$ (Solid circle)
* $G = 1.00 \rightarrow \mathbf{K = 4}$
* $G = 2.00 \rightarrow \mathbf{K = 5}$
* $G = 4.00 \rightarrow \mathbf{K = 8}$
* $G = 8.00 \rightarrow \mathbf{K = 11}$
* $G = 12.0 \rightarrow \mathbf{K = 13}$
* $G = 15.0 \rightarrow \mathbf{K = 15}$ (**Solid Block / Cyan clamp!**)

**Result:** `DV`'s typical values ($0.1 \dots 0.8$) now actively light up levels **1 through 4** instead of being frozen at 0!

---

### Method 2: Per-Matrix Scaling Factor (Gain Normalization)

If `DW` operates in $0 \dots 15$ (because it is divided only by $S_2 = 1$), but `DV` operates in $0 \dots 1.5$ (because it is divided by $S_V = 6336$):
* We can apply a **10× gain** to `DV` before calling `_DRAW_GRAD`:
  ```basic
  SA = M4 : GR = DV * 10 : GOSUB _DRAW_GRAD
  ```
* This stretches $0.0 \dots 1.5$ across the full $0 \dots 15$ ramp for `DV`, matching `DW`'s sensitivity!

---

### Adopted Implementation: Method 1 — SQR Compander

By using the single square root $\sqrt{|GR|} \times 3.88$:
* **G = 0 (or below 0.066):** Truncates to Level 0 — quiet / near-zero floor.
* **0.07 ≤ G ≤ 1.0:** Maps across **Levels 1 through 3**, providing smooth linear-like scaling for subtle nudges.
* **1.0 ≤ G ≤ 14.9:** Smoothly compresses medium and large nudges across **Levels 4 through 14**.
* **G ≥ 15.0:** Truncates to **Level 15**, displaying **Solid Block (code 160)** — instant visual alarm for clamped/saturated backprop.

```basic
_DRAW_GRAD:
P = SA + I * 40 + J
REM GRADIENT DISPLAY USING SQR-COMPANDER (0 TO 15)
K = INT(SQR(ABS(GR)) * 3.88) : IF K > 15 THEN K = 15
POKE P, GM(K)
POKE P + CA, GH(K)
RETURN
```
2. It handles both matrices seamlessly—`DV`'s subtle fractional steps get expanded across the first 5 glyphs, while `DW`'s larger values swing all the way through the upper registers up to 15!

And regarding **Option 2 (The Oscilloscope Loss Sparkline)** on rows 9–11: that will look incredible underneath this. Whenever you're ready, we can wire up that real-time EKG trace!

### Recommendation for Tomorrow
**Option 1 (Column Alignment)** or **Option 3 (Attention Lock)** give the most immediate diagnostic payoff, and both leave the screen rock-solid without scrolling. 

When we wire up the **AM matrix** tomorrow at `M5` (column 25), that top half of the screen is going to look like a million bucks! Have a great night!

---

## Oscilloscope Loss Sweep (Row 11)

### Overview
A real-time, single-row CRT-style oscilloscope loss trace rendered on **Row 11** (`OA = 1024 + 40 * 10`). As training proceeds, backpropagation loss `ER` is plotted across columns 0 to 39 using an in-place overwrite sweep (`XP`), wrapping back to column 0 without screen clears.

### 8-Level Vertical Bar Palette (No Empty Space)
Every level provides an exact **1-scanline ($1/8 = 12.5\%$) vertical height increment** anchored to the bottom baseline of the character cell:

| Level ($K$) | Fill % | Scanlines Solid | PETSCII Code | Screen Code `OB(K)` | Thermal Color `OC(K)` | Visual Pattern (Rows 0 to 7) |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **0** | **12.5%** | **1 / 8** | `164` | **`100`** | **Green (`5`)** | `........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`########` |
| **1** | **25.0%** | **2 / 8** | `175` | **`111`** | **Green (`5`)** | `........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`########`<br>`########` |
| **2** | **37.5%** | **3 / 8** | `185` | **`121`** | **Light Green (`13`)** | `........`<br>`........`<br>`........`<br>`........`<br>`........`<br>`########`<br>`########`<br>`########` |
| **3** | **50.0%** | **4 / 8** | `226` | **`98`** | **Yellow (`7`)** | `........`<br>`........`<br>`........`<br>`........`<br>`########`<br>`########`<br>`########`<br>`########` |
| **4** | **62.5%** | **5 / 8** | Rev `184` | **`248`** | **Yellow (`7`)** | `........`<br>`........`<br>`........`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########` |
| **5** | **75.0%** | **6 / 8** | Rev `183` | **`247`** | **Orange (`8`)** | `........`<br>`........`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########` |
| **6** | **87.5%** | **7 / 8** | Rev `227` | **`227`** | **Orange (`8`)** | `........`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########` |
| **7** | **100.0%** | **8 / 8** | Rev Space | **`160`** | **Red (`2`)** | `########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########`<br>`########` |

### PETSCII vs. Screen Code Translation Mechanics
Commodore BASIC uses PETSCII (`CHR$`), whereas Screen RAM ($0400–$07FF) stores physical Screen Display Codes indexing the Character Generator ROM ($D000):

1. **Shifted Graphics (PETSCII 160–191):**
   $$\text{Screen Code} = \text{PETSCII} - 64$$
   * `164 - 64 = 100` (Lower 1/8)
   * `175 - 64 = 111` (Lower 1/4)
   * `183 - 64 = 119` (Upper 1/4)
   * `184 - 64 = 120` (Upper 3/8)
   * `185 - 64 = 121` (Lower 3/8)
2. **Commodore-Key Graphics (PETSCII 192–254):**
   $$\text{Screen Code} = \text{PETSCII} - 128$$
   * `226 - 128 = 98` (Lower Half)
   * `227 - 128 = 99` (Upper 1/8)
3. **Reverse Video Logic:**
   Inverting a character in Screen RAM adds 128 (bit 7 set) to the base Screen Code:
   $$\text{Inverted Screen Code} = \text{Base Screen Code} + 128$$
   * **Reverse 184:** Base Screen Code 120 $\to 120 + 128 =$ **`248`** (5/8 bar)
   * **Reverse 183:** Base Screen Code 119 $\to 119 + 128 =$ **`247`** (6/8 bar = 75%)
   * **Reverse 227:** Base Screen Code 99 $\to 99 + 128 =$ **`227`** (7/8 bar = 87.5%)
   * **Reverse Space:** Base Screen Code 32 $\to 32 + 128 =$ **`160`** (8/8 solid block)

### Plotting Routine (`_PLOT_SCOPE`):
```basic
_PLOT_SCOPE:
K = INT(SQR(ER) * 10) : IF K > 7 THEN K = 7
POKE OA + XP, OB(K)
POKE OA + CA + XP, OC(K)
XP = XP + 1 : IF XP > 39 THEN XP = 0
RETURN
```

---

# Multi-Channel Tensor Implementation Plan (Modules 6000 & 7000)

## 1. Architectural Overview & Variable Strategy

The evolution from a 1D scalar model to a 4-channel tensor expands each token into **four orthogonal feature channels**:
* **$F_0$ (0): Magnitude** ($1 \dots 99$) — Raw numeric magnitude / intensity.
* **$F_1$ (1): Color** ($3 \dots 93$) — Scaled VIC-II color nibble ($0 \dots 15$).
* **$F_2$ (2): Parity** ($5 \dots 95$) — Scaled Odd/Even boolean bit ($0$ or $1$).
* **$F_3$ (3): Glyph** ($3 \dots 95$) — Scaled PETSCII character screen display code.

### Variable Naming & C64 BASIC V2 Rules
Commodore BASIC V2 only recognizes the **first two characters** of any variable name:
* Separate 1D arrays like `COLOR(I)` truncate to `CO(I)`, creating fatal collisions with `COUNT`, `CODER`, or `COL`.
* Separate 1D arrays (`CO()`, `OD()`, `GL()`, `MA()`) would force four duplicate, unrolled loops for every forward and backward pass, bloating code and starving the 6510 CPU.
* **Unified 2D Tensor:** Organizing features into a unified 2D matrix **`IN(NT-1, NF-1)`** solves naming conflicts and enables compact nested loops.
* **Disappearance of Scalar Positional Encoding:** The old scalar hack `X = PE(I)` is completely eliminated. Inside inner projection and gradient loops, it is replaced by **`IN(J, M)`**, where $M$ indexes feature channels $0 \dots 3$.

---

## 2. Memory Architecture & Storage Map

Weights are stored at `$C000` (49152) and mirrored by the floating-point shadow array `FW(0..31)`:

| Block | Address | Hex | Size | Mapping / Axes | Description |
| :--- | :---: | :---: | :---: | :--- | :--- |
| **$W_R$** | `49152` | `$C000` | 16 bytes | Spatial ($NT \times NT$, $J \to I$) | Routing / Synthesizer attention weights |
| **$W_V$** | `49168` | `$C010` | 16 bytes | Feature ($NF \times NF$, $M \to K$) | Shared feature channel projection matrix |
| **`FW(0..15)`** | BASIC RAM | N/A | 16 floats | Spatial ($J \to I$) | High-precision floating shadow weights for $W_R$ |
| **`FW(16..31)`**| BASIC RAM | N/A | 16 floats | Channels ($M \to K$) | High-precision floating shadow weights for $W_V$ |

* **Hardware POKEs:** Discrete INT8 quantized weights `POKE WR + OF, INT(W + 0.5)` keep the machine memory authentic.
* **Gradient Regulators:** When `RG = 1`, weight nudges `GV` and `DW` are clamped to $[-15, +15]$ to prevent exploding gradients.
* **Clipping Rails:** Shadow weights are clamped to $[0, 255]$ with zero-point at $127$.

---

## 3. Module 6000 Specification: Multi-Channel Loss (The Teacher)

### Mathematical Formulation
Instead of evaluating a single 1D scalar output, Module 6000 performs a **multi-channel radar sweep across all 16 tensor cells** ($NT \times NF = 4 \times 4$):

1. **Per-Channel Normalized Target:**
   $$T_1 = \frac{\text{TG}(I, K)}{\text{MV}}$$
2. **2D Error Tensor $\text{ES}(I, K)$:**
   $$\text{ES}(I, K) = \text{OP}(I, K) - \frac{\text{TG}(I, K)}{\text{MV}}$$
3. **Total Mean Squared Error ($\text{ER}$):**
   $$\text{ER} = \frac{1}{NT \times NF} \sum_{I=0}^{NT-1} \sum_{K=0}^{NF-1} (\text{ES}(I, K))^2$$

### Diagnostic Utility
* If the network predicts the correct character glyph at the target position, but in the wrong color, the Glyph channel error will be near $0.0$ while the Color channel error spikes, sending a focused corrective gradient backward.
* Total loss `ER` directly feeds the Row 11 Oscilloscope Loss Sweep (`_PLOT_SCOPE`).

### Drop-In BASIC V2 Code (Module 6000)
```basic
6000 REM ***************************************************
6010 REM MODULE 6000: MULTI-CHANNEL LOSS CALCULATION
6020 REM ***************************************************
6030 ER = 0
6040 FOR I = 0 TO NT - 1
6050   FOR K = 0 TO NF - 1
6060     REM T1: NORMALIZE TARGET TO 0.0-1.0
6070     T1 = TG(I, K) / MV
6080     D = OP(I, K) - T1
6090     ES(I, K) = D : REM STORE CHANNEL ERROR SIGNAL
6100     ER = ER + (D * D) : REM ACCUMULATE SQUARED ERROR
6110   NEXT K
6120 NEXT I
6130 REM MEAN SQUARED ERROR ACROSS ALL 16 TENSOR CELLS
6140 ER = ER / (NT * NF)
6150 RETURN
```

---

## 4. Module 7000 Specification: Dual Gradient Descent & Backpropagation

Module 7000 executes a decoupled three-phase backpropagation pass:

```
[ES(I, K): 4x4 Output Errors]
       │
       ▼ (Phase 1: AM Transpose Routing)
[EV(J, K): 4x4 Token-Channel Errors]
       │
       ├────────────────────────────────────────┐
       ▼ (Phase 2: Sequence Accumulation)       ▼ (Phase 3: Multi-Channel Pooling)
[ΔWV(M, K): 4x4 Feature Projection]     [ΔWR(I, J): 4x4 Spatial Routing]
       │                                        │
       ▼                                        ▼
POKE $C010..$C01F                        POKE $C000..$C00F
```

### Phase 1: Spatial Error Routing via Attention Transpose ($A \to EV$)
Attention routed all four channels across time during inference. Therefore, error signals $\text{ES}(I, K)$ must route backwards across the transpose of the attention map $\text{AM}(I, J)$:
$$\text{EV}(J, K) = \sum_{I=0}^{NT-1} \text{AM}(I, J) \cdot \text{ES}(I, K)$$
* $\text{EV}(J, K)$ is the backpropagated error attributable to token $J$'s feature channel $K$.
* Loops: $4 \times 4 \times 4 = 64$ floating-point multiplications.

### Phase 2: Updating Shared Feature Projection $W_V$ ($M \to K$)
$W_V$ is a $4 \times 4$ matrix connecting input feature channel $M$ to projected value channel $K$. By the multivariate chain rule:
$$\frac{\partial \text{Loss}}{\partial W_V(M, K)} = \sum_{J=0}^{NT-1} \text{EV}(J, K) \cdot \frac{\text{IN}(J, M)}{S_V}$$
* **Input Feature Driving Gradient:** $\text{IN}(J, M)$ replaces the scalar $X$.
* **Sequence-Wide Accumulation:** Gradients are summed across all sequence tokens $J = 0 \dots 3$. This forces $W_V$ to remain strictly **permutation-invariant** across sequence positions.
* Loops: $4 \times 4 \times 4 = 64$ floating-point multiplications.

### Phase 3: Spatial Routing Update with Multi-Channel Pooling ($J \to I$)
The spatial routing weight $W_R(I, J)$ connects sequence position $J$ to query position $I$. In the multi-channel tensor, the routing gradient **pools contrastive evidence across all four feature channels**:
$$\text{DA} = \sum_{K=0}^{NF-1} \text{ES}(I, K) \cdot \left(\text{VV}(J, K) - \text{OP}(I, K)\right)$$
$$\Delta W_R(I, J) = \left(\frac{\text{DA}}{S_2}\right) \cdot L_2$$
* **Multi-Channel Synergy:** When token $J$ matches query position $I$ across Glyph, Color, Parity, AND Magnitude, all four channels reinforce the routing weight simultaneously ($4\times$ convergence torque).
* Loops: $4 \times 4 \times 4 = 64$ floating-point multiplications.

### Drop-In BASIC V2 Code (Module 7000)
```basic
7000 REM ***************************************************
7010 REM MODULE 7000: DUAL GRADIENT DESCENT & UPDATE
7020 REM ***************************************************
7030 REM === 1. ROUTE ERRORS BACKWARD THROUGH ATTENTION ===
7040 FOR J = 0 TO NT - 1
7050   FOR K = 0 TO NF - 1
7060     EV(J, K) = 0
7070     FOR I = 0 TO NT - 1
7080       EV(J, K) = EV(J, K) + (AM(I, J) * ES(I, K))
7090     NEXT I
7100   NEXT K
7110 NEXT J

7120 REM === 2. UPDATE SHARED W_V (FEATURE CHANNELS 4X4) ===
7130 FOR M = 0 TO NF - 1
7140   FOR K = 0 TO NF - 1
7150     OF = M * NF + K
7160     OV = 16 + OF : REM SHADOW ARRAY OFFSET FOR W_V
7170     GV = 0
7180     FOR J = 0 TO NT - 1
7190       REM IN(J, M) REPLACES THE OLD SCALAR X!
7200       GV = GV + (EV(J, K) * IN(J, M) / SV) * LR
7210     NEXT J
7220     IF RG = 1 AND GV > 15 THEN GV = 15
7230     IF RG = 1 AND GV < -15 THEN GV = -15
7240     FW(OV) = FW(OV) - GV
7250     W = FW(OV)
7260     IF W < 0 THEN W = 0 : FW(OV) = 0
7270     IF W > 255 THEN W = 255 : FW(OV) = 255
7280     POKE WV + OF, INT(W + 0.5)
7290   NEXT K
7300 NEXT M

7310 REM === 3. UPDATE ROUTING MATRIX W_R (SPATIAL ATTENTION 4X4) ===
7320 FOR J = 0 TO NT - 1
7330   OF = J
7340   FOR I = 0 TO NT - 1
7350     OT = OF
7360     DA = 0
7370     REM CONTRASTIVE ERROR SUMMED OVER ALL 4 FEATURE CHANNELS!
7380     FOR K = 0 TO NF - 1
7390       DA = DA + ES(I, K) * (VV(J, K) - OP(I, K))
7400     NEXT K
7410     DW = (DA / S2) * L2
7420     IF RG = 1 AND DW > 15 THEN DW = 15
7430     IF RG = 1 AND DW < -15 THEN DW = -15
7440     FW(OT) = FW(OT) - DW
7450     W = FW(OT)
7460     IF W < 0 THEN W = 0 : FW(OT) = 0
7470     IF W > 255 THEN W = 255 : FW(OT) = 255
7480     POKE WR + OF, INT(W + 0.5)
7490     OF = OF + NT
7500   NEXT I
7510 NEXT J
7520 RETURN
```

---

## 5. MOS 6510 Performance & Execution Profile

1. **Multiplication Budget:**
   * Phase 1 ($EV$ routing): $4 \times 4 \times 4 = 64$ operations.
   * Phase 2 ($W_V$ updates): $4 \times 4 \times 4 = 64$ operations.
   * Phase 3 ($W_R$ updates): $4 \times 4 \times 4 = 64$ operations.
   * **Total Backprop Multiplications:** **192**.
2. **Speed Benchmark:**
   * At 1.02 MHz CPU clock, Commodore BASIC V2 executes 192 floating-point multiplications and loop overhead in **approximately 1.8 seconds**.
   * In VICE C64SC Warp Mode (`Alt + W`), execution drops to **sub-50 milliseconds**.
3. **Garbage Collection (GC) Immunity:**
   * Modules 6000 and 7000 perform **zero dynamic string manipulation** (no string concatenation `+`, no `STR$()`, no `MID$()`).
   * Backpropagation never stalls on Commodore BASIC's notorious multi-second string garbage collector.
4. **Dashboard Compatibility:**
   * Because both $W_R$ ($NT \times NT$) and $W_V$ ($NF \times NF$) are $4 \times 4$, the 5-matrix VIC-II display (Rows 4–8) remains geometrically intact:
     `WR (Cols 1-4) | WV (Cols 8-11) | AM (Cols 15-18) | DW (Cols 22-25) | DV (Cols 29-32)`.
   * Gradient metrics continue to feed the SQR compander and the Row 11 Oscilloscope Loss Sweep.
