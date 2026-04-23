# PROJECT JOSHUA: FULL SPECTRUM PROTOCOL
## Mission: Single-Layer Transformer on Commodore 64 BASIC V2

### 1. INTERFACE & TRANSLATION
- **Case Sensitivity:** Code can be in uppercase if #uppercase preprocessor is used in VS64
- **Line Numbers:** Use #lineskip and auto line numbering in VS64.  Therefore, example code does not need line numbers.
- **Reserved Words:** NEVER use reserved words as variables. (e.g., VAL, POS, TO, IF, OR, AND, INT, ABS).
- **Variable Truncation:** The C64 only recognizes the FIRST TWO characters of a variable name. 
  - V1 and V2 are distinct. 
  - VV1 and VV2 are the SAME variable (VV).
  - However, type identifiers count as distinct namespaces. V1, V1%, and V1$ are three completely separate variables stored in three different memory tables.

### 2. MEMORY ARCHITECTURE
- **$C000 (49152):** Weights storage (Q, K, V matrices).
- **$0400 (1024):** Screen RAM. Visualizations must be offset to the right (Column 30+) to avoid scrolling text.
- **$D800 (55296):** Color RAM for neural activation feedback.
- **Scaling:** use Integer Arrays (e.g., DIM Q%(16)) to save memory (2 bytes per element instead of 5 bytes). But for our hot loops (like the dot-product matrix multiplication), we must pull those values out into standard float variables (e.g., Q and K), do the math, and only convert back to % when saving. Scale math by 10 or 100 to avoid overflow (>32767).

### 3. MATHEMATICAL STRATEGY
- **Weights:** Stored as 0-255 using POKE. Converted to signed values via `(PEEK(A)-127)`.
- **Dot Product:** Calculated as sum of (Q% * K%). Must be scaled down before final output. If we find the FOR...NEXT loops for the Q * K dot products are chugging too hard, we can drop into monitor mode and write a 50-byte 6510 Assembly routine at $C000 that handles the matrix multiplication, calling it instantly with SYS 49152.
- **Softmax:** Use linear approximation or step-functions for now. Future upgrade: $C800 Lookup Table.

### 4. MODULE DIRECTORY
- 0000:    Main Control Loop & Screen Setup
- 1000:    Initialization & Weight Randomization
- 2000:    Embedding (Token to Vector)
- 3000:    Attention (Q, K, V Matrix-Vector Multiplies)
- 4000:    Output Logic (Dot Product & Normalization)
- 5000:    Visualization (POKE to Screen/Color RAM)
- 6000:    Training (Nudge/Adjustment routines)
- 7000:    Loss Calculation (The Teacher). Measures how far the prediction is from the truth.
- 8000:    Positional Encoding. Injects the "sense of time/order" into the embeddings.
- 9000:    Softmax Lookup Table. Start with Linear approximation. Pre-calculates $e^x$ to give the model that "sharp" AI decision-making.

## 5. MISSION OBJECTIVES
## 8. DEFINITIONS & SCOPE (REVISED)
- **Task:** Positional Circular Shift (Left).
- **Example:** Input [A, B, C, D] -> Output [B, C, D, A].
- **Data:** 4 positions, values 0-9.
- **Attention Goal:** The model must learn to attend to index (i+1) to calculate the value for index (i).
- **Output (O%):** A 4-dimension vector representing the predicted values for the current sequence.
- **Success Criteria:** Minimize 'ER' (Error) until:
  - O%(0) matches IN%(1)
  - O%(1) matches IN%(2)
  - O%(2) matches IN%(3)
  - O%(3) matches IN%(0)
- **Attention Logic:** The model is successful when it 'attends' (links) the Query of position [i] to the Key of position [i+1].
- **Inference Speed:** Target < 8 seconds per sequence.
- **Convergence:** Model should show 'Diagonal Attention' within 150 training nudges.
- **Memory Usage:** Minimal changes to the $C000 block; fits easily within standard BASIC RAM.