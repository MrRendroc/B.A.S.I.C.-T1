10 rem --- transformer init module ---
20 print "{clr}{white}initializing system..."
30 ba=49152: rem weights start at $c000
40 sc=100: rem scaling factor (fixed point)
50 dm=4: rem dimension (4x4)
60 print "setting up weight matrices..."
70 for i=0 to 63: rem 16 weights each for q,k,v,o
80 w=int(rnd(1)*200)-100: rem random -100 to 100
90 poke ba+i, w+127: rem store with offset
100 next i
110 print "memory map secured."
120 print "weights at $c000-$c03f"
130 print "system ready."
140 end
