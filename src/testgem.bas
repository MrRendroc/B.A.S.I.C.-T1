10 rem --- project joshua: b.a.s.i.c. t-1 v1.0 ---
20 print "{clr}{white}";: poke 53280,0: poke 53281,0
30 gosub 1000: rem initialization
40 print "{home}{down*6}{white}input token (0-3): ";: input t%
50 rem --- main loop ---
60 print "{home}{down*2}token (0-3): ";: input t%
70 if t%<0 or t%>3 then 60
80 gosub 2000: rem embedding
90 gosub 3000: rem attention
100 gosub 4000: rem output
110 gosub 5000: rem visualize
120 print "{right*15}score:";sc
130 goto 60

1000 rem --- memory & weight init ---
1010 ba=49152: dim q%(4),k%(4),v%(4),x%(4),e%(4,4),o%(4)
1020 for i=0 to 63: poke ba+i, rnd(1)*255: next i
1030 for i=0 to 3: for j=0 to 3: e%(i,j)=int(rnd(1)*20): next j,i
1040 print "system ready.": return

1500 rem --- oracle: 4-token reverse ---
1510 print "{down}input 4 digits (0-9):"
1520 for i=0 to 3: input in%(i): next i
1530 for i=0 to 3: tg%(i,in%(3-i))=100: next i: rem reverse map
1540 return

2000 rem --- embedding pass ---
2100 for i=0 to 3: x%(i)=e%(t%,i): next i: return

3000 rem --- attention pass ---
3100 for i=0 to 3: v=0: for j=0 to 3: v=v+(peek(ba+i*4+j)-127)*x%(j): next j
3110 q%(i)=v/10: next i
3200 for i=0 to 3: v=0: for j=0 to 3: v=v+(peek(ba+16+i*4+j)-127)*x%(j): next j
3210 k%(i)=v/10: next i
3300 for i=0 to 3: v=0: for j=0 to 3: v=v+(peek(ba+32+i*4+j)-127)*x%(j): next j
3310 v%(i)=v/10: next i: return

4000 rem --- attention score & output ---
4010 for i=0 to 3: sc=0: for j=0 to 3
4020 sc=sc+(q%(i)*k%(j))/10: next j
4030 rem scale and apply to value vector
4040 o%(i)=int((v%(i)*sc)/100): next i
4050 return

5000 rem --- norad visualization (far right) ---
5100 for i=0 to 3: for j=0 to 3
5105 qa=q%(i): ka=k%(j)
5106 pr=qa*ka
5110 vv=abs(pr)/50: rem increased divisor (less sensitivity)
5120 co=1: rem white (quiet)
5130 if vv>5 then co=8: rem orange (active)
5140 if vv>15 then co=7: rem yellow (hot!)
5150 p=1024+30+i*40+j: rem moved to column 30
5160 poke p,160: poke p+54272,co
5170 next j: next i: return

6000 rem --- training (stochastic nudge) ---
6100 for i=0 to 63: w=peek(ba+i): if rnd(1)>0.5 then w=w+5: else w=w-5
6110 if w<0 then w=0: if w>255 then w=255
6120 poke ba+i,w: next i: return

7000 rem --- loss calculation (the teacher) ---
7010 er=0: for i=0 to 3
7020 di=o%(i)-tg%(i): rem difference
7030 er=er+(di*di): rem squared error
7040 next i: er=int(er/10)
7050 print "{down}{yellow}current error:";er
7060 if er<be or be=0 then be=er: return: rem "be" is best error
7070 rem if error got worse, we need a way to revert (logical)
7080 return

8000 rem --- positional encoding ---
8010 for i=0 to 3: pe=peek(49408+ps*4+i)-127
8020 x%(i)=x%(i)+pe: next i: rem ps is the current slot (0-3)
8030 return

9000 rem --- softmax exp lookup table ---
9010 print "generating exp table..."
9020 for i=0 to 255
9030 ev=int(exp(i/50)*10): rem scale exp(0..5)
9040 if ev>255 then ev=255
9050 poke 51200+i, ev: next i
9060 return
