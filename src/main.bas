#lowercase
#linestep 10

10 rem project joshua: b.a.s.i.c-t1 a tiny transformer in basic
rem This is a proof of concept for a transformer architecture implemented in BASIC

rem ***************************************************
rem module 0000: configuration, initialization & weight randomization
rem ***************************************************

rem configuration parameters
nt = 4 : rem number of tokens in our sequence

if nt > 16 then print "error: nt too large for packing algorithm." : end
mv = 99 : rem limit to two-digit tokens for clean display and position encoding
ps = 100 : rem positional encoding step (must be > max token value for clean separation)

rem scale the attention output down to prevent ?overflow errors
sc = 10000 : rem scale factor for projection (safety)
s2 = 1     : rem softmax scaling (intelligence)

print chr$(147); : rem clear screen
print "initializing project joshua..."
print "allocating $c000 block for tensors..."

rem establish memory pointers
rem we need nt*nt weights for each matrix.
wq = 49152 : rem $c000 - query weights start

rem check if nt is too large for our 4k memory block ($c000-$cfff)
if (wq + (3 * nt * nt)) > 53248 then print "error: nt too large for memory." : end

wk = wq + nt * nt : rem key weights start
wv = wk + nt * nt : rem value weights start

rem seed the random number generator using the jiffy clock
sd = rnd(-ti)

rem randomize weights (0 to 255)
rem three matrices: query, key, value. each nt*nt weights.
rem 127 will act as our zero-point when we peek them later
rem storage : flat/row-major.
for i = 0 to (3 * nt * nt) - 1
    wt = int(rnd(1) * 256)
    poke wq + i, wt
next i

print "weights randomized and stored in ram."

rem dimension arrays for our 4-token sequence
rem input data, targets, positional encoding, and output prediction
dim in(nt - 1) : dim tg(nt - 1) : dim pe(nt - 1) : dim op(nt - 1)

rem query, key, and value intermediate vectors
dim qv(nt - 1): dim kv(nt - 1) : dim vv(nt - 1)

rem nt x nt attention matrix (scaled values use floating point)
dim am(nt - 1, nt - 1)

print "arrays dimensioned."
print "wopr is listening."

#lineskip 1000
rem ***************************************************
rem module 1000: main control loop
rem ***************************************************

print "establishing link to wopr..."

menu1:
print "========================================"
print "    b.a.s.i.c - t1: global command      "
print "========================================"
print " 1. infer (single seq forward pass)"
print " 2. train (commence learning epochs)"
print " 3. save network weights to disk"
print " 4. load network weights from disk"
print " 5. terminate connection"
print "========================================"

rem get user command
input "  command"; op

rem user inference
ui = 0 
rem route the launch codes!
if op = 1 then ui = 1
if op = 1 or op = 2 then gosub 2000
if op = 5 then goto quit
goto menu1

quit:
print "terminating connection. goodbye."
end

#lineskip 2000
rem ***************************************************
rem module 2000: input tokens
rem ***************************************************

if ui = 0 then goto inpgen

inptk:
print "entering inference mode..."
rem user input tokens
for i = 0 to nt - 1
    rem get user input for each token in the sequence
    input "input token (0-99): "; tk
    in(i) = tk
    if tk < 0 or tk > mv then gosub badtk
next i

goto finishinp

badtk:
print "invalid token"
i=i-1
return

#lineskip 2500
inpgen:
print "entering training mode..."
print "generating training sequence:": print "[";

rem generate a random 4-token sequence (digits 0-9)
for i = 0 to nt - 1 
    rem pick a random target token
    tk = int(rnd(1) * mv)
    in(i) = tk
    
    rem str$() adds a leading space for positive numbers
    rem we use mid$() to strip it out for a clean display
    print mid$(str$(tk), 2);
    if i < nt - 1 then print ",";

next i
print "]"

finishinp:
rem calculate circular shift targets (shift left)
for i = 0 to nt - 2 : tg(i) = in(i + 1) : next i
tg(nt - 1) = in(0)


#lineskip 3000
rem ***************************************************
rem module 3000: positional encoding subroutine
rem ***************************************************

print "injecting positional encoding..."

for i = 0 to nt - 1
    rem simple positional encoding: token value + (position * ps) for two digit input
    pe(i) = in(i) + (i * ps)
next i

print "vectors ready for the attention matrix."


#lineskip 4000
rem ***************************************************
rem module 4000: attention (q, k, v multi)
rem ***************************************************

print "calculating q, k, v projections..."

rem wq, wk, wv procedurally set in mod 1000
 
rem loop through the columns of our weight matrices
for i = 0 to nt - 1
    
    rem initialize fast float accumulators for the dot products
    q = 0 : k = 0 : v = 0
    
    rem calculate initial memory offset for column i
    of = i
    
    rem loop through the rows (our input vector elements)
    for j = 0 to nt - 1
        
        rem load the packed byte into a fast float
        x = pe(j)
        
        rem peek weights and subtract 127 to get signed values (-127 to +128)
        rem access : column-traversal
        w1 = peek(wq + of) - 127
        w2 = peek(wk + of) - 127
        w3 = peek(wv + of) - 127

        rem multiply input by weight and accumulate
        q = q + (x * w1)
        k = k + (x * w2)
        v = v + (x * w3)
        
        rem increment offset to the next row in the same column
        of = of + nt
        
    next j
    
    qv(i) = q / sc
    kv(i) = k / sc
    vv(i) = v / sc
    
    print "[";qv(i),kv(i),vv(i);"]"

next i

print "projections complete. vectors stored."


#lineskip 5000
rem ***************************************************
rem module 5000: output logic (attention map)
rem ***************************************************

print "building attention matrix..."

rem i = current token we are calculating for (query)
for i = 0 to nt - 1
    
    rem initialize max variable for the softmax shift
    rem -99999 is our 8-bit version of negative infinity!
    mx = -99999
    
    rem j = the token we are looking at (key)
    for j = 0 to nt - 1
        
        rem calculate outer product and scale for softmax!
        am(i,j) = (qv(i) * kv(j)) / s2
        
        rem find the highest score in this row for the shift
        if am(i,j) > mx then mx = am(i,j)
        
    next j
    
    rem jump to module 9000 to apply the softmax math
    gosub 9000
    
    rem now we multiply our probabilities by the value vector
    rem to get the final output for this position
    op = 0
    for j = 0 to nt - 1
        op = op + (am(i,j) * vv(j))
    next j
    
    rem pack the final prediction safely back into an integer
    op(i) = op
    
next i

print "inference complete. predictions locked."

print "predictions:" : print "[";
for i = 0 to nt - 1
    print op(i) " ";
next i
print "]"

return

#lineskip 9000
rem ***************************************************
rem module 9000: softmax (with max-shift hack)
rem ***************************************************

rem sm is our sum accumulator for the denominator
sm = 0

for j = 0 to nt - 1
    rem apply the max-shift and calculate e^x safely!
    am(i,j) = exp(am(i,j) - mx)
    
    rem add to our running total
    sm = sm + am(i,j)
next j

rem divide each score by the sum to get the final probability (0.0 to 1.0)
for j = 0 to nt - 1
    am(i,j) = am(i,j) / sm
next j

return