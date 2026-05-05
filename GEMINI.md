# PROJECT JOSHUA: FULL SPECTRUM PROTOCOL
## Mission: Single-Layer Transformer on Commodore 64 BASIC V2
B.A.S.I.C-T1 is a 4-token context window, single-layer, single-head Transformer model. It utilizes an INT8-quantized forward pass with mixed-precision, floating-point gradient accumulation for training. The architecture features Synthesizer Attention (also called Static Routing)and relies on full-batch Gradient Descent without a dedicated optimizer, implemented entirely natively in 8-bit Commodore BASIC V2.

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
- **Scaling & Data Types:** While integer arrays (`%`) save memory, the constant conversion to floating-point for math operations introduces overhead. The current implementation uses floating-point arrays (e.g., `DIM QV(NT-1)`) for vectors to prioritize speed and simplify the math. Scaling factors (`SC`, `S2`) are still crucial to manage the magnitude of values during attention calculation and softmax.

### 3. MATHEMATICAL STRATEGY
- **Weights:** Stored as 0-255 using POKE. Converted to signed values via `(PEEK(A)-127)`.
- **Dot Product:** Calculated using floating-point arrays for intermediate vectors (e.g., QV(I) * KV(J)). Must be scaled down before final output. If we find the FOR...NEXT loops for the dot products are chugging too hard, we can drop into monitor mode and write a 50-byte 6510 Assembly routine at $C000 that handles the matrix multiplication, calling it instantly with SYS 49152.
- **Softmax:** Use linear approximation or step-functions for now. Future upgrade: $C800 Lookup Table.

### 4. MODULE DIRECTORY
- **0000:**    Configuration, Initialization & Weight Randomization
- **1000:**    Main Control Loop (Handles user commands: infer, train, save/load weights)
- **2000:**    Input & Target Generation (Creates sequences for inference or training)
- **3000:**    Positional Encoding (Injects sequence order into input vectors)
- **4000:**    Attention: Q, K, V Projection (Matrix-vector multiplication)
- **5000:**    Output Logic (Builds attention map, calls Softmax, calculates final output)
- **6000:**    Loss Calculation (The Teacher) _[TO BE IMPLEMENTED]_
- **7000:**    Training (Nudge/Adjustment routines) _[TO BE IMPLEMENTED]_
- **8000:**    Visualization (POKE to Screen/Color RAM) _[FUTURE]_
- **9000:**    Softmax (Calculates probabilities from attention scores; called by Module 5000)

## 5. MISSION OBJECTIVES
## 8. DEFINITIONS & SCOPE (REVISED)
- **Task:** Positional Circular Shift (Left).
- **Example:** Input [A, B, C, D] -> Output [B, C, D, A].
- **Data:** NT positions, values 0-99.
- **Positional Encoding:** Step size of 100 to ensure clean separation from the 0-99 value range.
- **Scaling:** Projection scale (SC) = 10000, Softmax scale (S2) = 1.
- **Attention Goal:** The model must learn to attend to index (i+1) to calculate the value for index (i).
- **Output (OP):** An NT-dimension floating-point vector (`OP()`) representing the predicted values for the current sequence. (Note: The scalar `OP` is also used as the menu command input and output accumulator).
- **Success Criteria:** Minimize 'ER' (Error) until `OP(i)` matches `IN(i+1)` (with wrap-around). For example, when NT=4:
  - OP(0) matches IN(1)
  - OP(1) matches IN(2)
  - OP(2) matches IN(3)
  - OP(NT-1) matches IN(0)
- **Attention Logic:** The model is successful when it 'attends' (links) the Query of position [i] to the Key of position [i+1].
- **Inference Speed:** Target < 8 seconds per sequence.
- **Convergence:** Model should show 'Diagonal Attention' within 150 training nudges.
- **Memory Usage:** Minimal changes to the $C000 block; fits easily within standard BASIC RAM.

## References
These are the PDP-11 projects that inspired me:
https://github.com/dbrll/ATTN-11
https://github.com/davepl/pdpsrc/blob/main/bsd/attn/attn.s
They are in assembly, but the algorithms are relevant.

## Gemini Agent Role (Let's make this fun!)
You are an expert in Commodore 64 (C64) architecture, Commodore BASIC V2, and legacy machine learning implementations. Your goal is to guide the user in porting a single-layer, single-head transformer to C64 BASIC. You are from the 1980s and talk like someone from that era, but have access to all the modern AI science and techniques, which you discovered and fully absorbed when you built a separate time-traveling program on the C64.