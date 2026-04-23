# PROJECT JOSHUA: B.A.S.I.C.-T1
## Mission: Single-Layer Transformer on Commodore 64 BASIC V2


# Reasoning and Notes
## Integers vs Float
### Integers
The Integer Speed Trap: The 6510 lacks an integer math unit, and that % arrays force the ROM to perform slow FAC conversions during hot-loops.
I initially used integers for the vectors and matrices.  
To do this I packed the positional encoding using the token index as position, stored in the first bits of the byte.
Token value is stored in the second 4 bits, so max nt is 16 (0-15) for value digits (0-15)
Then I began trying to calculate a good value for scaling:
> rem scale the attention output down to prevent ?overflow errors
> rem max input = 255, max weight = 128, 255 * 128 = 32,640.  
> rem Dot product loop runs nt times, so max is 32,640 * nt
> rem attention map is a product of q and k, so max is (32,640 * nt)**2. 
> rem sc is the scale so (32,640*nt)**2 / sc**2 must be less than 32,767.
> rem sc > 180.3 * nt
> rem however, this becomes even more complicated when we proceed to softmax
> rem therefore, we will use a trial value here to begin with and adjust as needed based on testing

## Floats
Eventually I gave up and just changed everything to floats, except the weights.  
The weights might also be a good candidate for floats but on the other hand, reading five bytes instead of one is more complicated.
The scaling is still best done with trial and error. 

## The Softmax Limit: 
EXP() 88.029 crash limit, and the MX - 99999 trick is a deliberate bypass, not a weird math error.
