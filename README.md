# PROJECT: B.A.S.I.C.-T1
## Mission: Single-Layer Transformer on Commodore 64 BASIC V2

> **Note:** This is a work-in-progress hobby experiment exploring neural network architectures on vintage 8-bit hardware. It is provided as-is for reference and curiosity, and is not actively maintained for general support.

B.A.S.I.C-T1 is a 4-token context window, single-layer, single-head Transformer model. It utilizes an INT8-quantized forward pass with mixed-precision, floating-point gradient accumulation for training. The architecture features Synthesizer Attention (also called Static Routing)and relies on full-batch Gradient Descent without a dedicated optimizer, implemented entirely natively in 8-bit Commodore BASIC V2.

## 1. Architecture & Strategy
### 1.1. Model Architecture
- **Type:** Single-layer, single-head Transformer.
- **Context Window:** 4 tokens.
- **Attention:** Synthesizer Attention (Static Routing). The `WR` routing matrix is used directly as the attention map, bypassing the need for Q/K dot products. This was a deliberate choice to avoid the forced symmetry of a Q/K matrix.
- **Training:** Full-batch Gradient Descent.

### 1.2. C64 Implementation Details
- **Language:** Commodore BASIC V2.
- **Forward Pass:** INT8-quantized.
- **Training:** Mixed-precision with floating-point gradient accumulation.
- **Weights:** Stored as 8-bit unsigned integers (0-255) at memory location `$C000`. They are converted to signed values `(PEEK(A)-127)` during use.
- **Vectors:** Floating-point arrays are used for vectors (`IN()`, `OP()`, etc.) to prioritize speed over memory, avoiding slow integer-to-float conversions in math-heavy loops.

## 1.3 Parameters
- **Data:** NT positions, values 0-MV.  Initial testing set to 4 and 99.
- **Positional Encoding:** Step size of PS to ensure clean separation from the 0-MV value range.  If MV is 99, PS = 100.
- **Scaling:** Set by calculating maximum possible values and targeting range.  In loss calculations before Softmax: -2.0 to 10.0.  Magnitude less than zero too small; greater than 20 too large.
SV : Calibrates weight of 191 as 1.0
S2 : Softmax Temperature
LR : user control over learning rate
### 1.4. Memory Map
- **`$C000` (49152):** Weight matrix storage (`WR` and `WV`).
- **`$0400` (1024):** Screen RAM. Visualizations must be offset to avoid text scroll.
- **`$D800` (55296):** Color RAM for visualizing neural activations.

## 2. Mission Objective: Positional Circular Shift
- **Task:** Learn a positional circular shift to the left.
- **Example:** Input `[A, B, C, D]` -> Target Output `[B, C, D, A]`.
- **Success:** The model must learn to attend to the key of position `i+1` to produce the output for position `i`. This will manifest as a "diagonal attention" pattern in the routing matrix.

## 3. How to Use

_(This section can be filled out to describe the main control loop commands)_
- **`INFER`**: ...
- **`TRAIN`**: ...
- **`SAVE/LOAD`**: ...

## 4. Module Directory

- **0000:** Configuration, Initialization & Weight Randomization
- **1000:** Main Control Loop (Handles user commands: `INFER`, `TRAIN`, `SAVE`/`LOAD`)
- **2000:** Input & Target Generation (Creates sequences for inference or training)
- **3000:** Positional Encoding (Injects sequence order into input vectors)
- **4000:** Value Vector Projection (Matrix-vector multiplication using `WV`)
- **5000:** Output Logic (Builds attention map from `WR`, calls Softmax, calculates final output)
- **6000:** Loss Calculation (The Teacher)
- **7000:** Training (Nudge/Adjustment routines for `WR` and `WV`)
- **8000:** Visualization (POKE to Screen/Color RAM) _[FUTURE]_
- **9000:** Softmax (Calculates probabilities from attention scores; called by Module 5000)

## 5. Development Notes & C64 Coding Guide

### 5.1. Development Environment
- **Editor:** Visual Studio Code
- **Toolchain:** VS64 Extension (enables preprocessor directives and labels)
- **AI Assistant:** Gemini Code Assist, Gemini 3 Pro

### 5.2. C64 BASIC V2 Constraints
- **Case Sensitivity:** Code can be written in uppercase if the `#uppercase` preprocessor directive is used in VS64.
- **Line Numbers:** Handled by VS64's auto-numbering and `#lineskip` directive.
- **Reserved Words:** **NEVER** use BASIC reserved words as variables (e.g., `VA`, `PO`, `FN`).
- **Variable Truncation:** The C64 interpreter only recognizes the **FIRST TWO** characters of a variable name.
  - `V1` and `V2` are distinct.
  - `VV1` and `VV2` are treated as the **SAME** variable (`VV`).
  - Type identifiers create separate namespaces: `V1`, `V1%`, and `V1$` are three different variables.

### 5.3. Design Choices
- **Integers vs. Floats:** Floating-point arrays were chosen for vectors despite using more memory. The 6502 CPU lacks an integer math unit, and BASIC's constant conversion from integer types (`%`) to the Floating-Point Accumulator (FAC) for calculations is notoriously slow. This choice prioritizes execution speed in the critical loops.
- **Positional Encoding:** When using integers I packed the positional encoding using the token index as position, stored in the first bits of the byte.
Token value is stored in the second 4 bits, so max nt is 16 (0-15) for value digits (0-15)
When I changed to floats, I just added a value (100) greater than the input values (0-99)
- **Softmax Limit:** The `EXP()` function in C64 BASIC crashes if the input exceeds `88.029`. All calculations leading into Softmax must be scaled to prevent this.

## 6. References
- These PDP-11 assembly projects provided inspiration for tackling attention on vintage hardware:
  - https://github.com/dbrll/ATTN-11
  - https://github.com/davepl/pdpsrc/blob/main/bsd/attn/attn.s
