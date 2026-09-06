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
