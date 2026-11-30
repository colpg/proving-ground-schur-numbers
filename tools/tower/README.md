# A search to start from

Three small tools for the records with 7 to 10 colours. They reach the lengths of the records and,
so far, not one number more. The goal's README says what they did when they were last run. They
are here so that whoever wants to try `schur_7_ge_1779`, `schur_8_ge_5846`, `schur_9_ge_18921` or
`schur_10_ge_62374` does not start from nothing.

## The construction

The registry's notes on its records for 8 and 10 colours describe a tower: a colouring with k + 1
colours is built on one with k. They say its shape was read off the colourings for 7 and 9. Read
from those colourings, one level looks like this. Let c be a
colouring of 1 … M - 1 with k colours that has no x + y = z in one colour, also not around the
circle of length M (so x + y = z + M counts too). For a zone length R put N = 3M + R. The new
colouring of 1 … N - 1 has

| Numbers | Colour |
| --- | --- |
| 1 … M - 1, the head | x has the colour c(u · x mod M), for a multiplier u |
| M … M + R, the zone | mixed: its lower part carries the head on, its upper part has the new colour |
| M + R + 1 … 2M - 1, the core | the new colour |
| 2M … N - 1 | the mirror image: N - x has the colour of x |

In the registry's colourings the multiplier is 2 at one level and 1/2 modulo M at the next, in
turn, and four numbers matter more than the others: M and 2M + R have the new colour, and M + R
and 2M have a colour of the level below. That plain start still holds sums in one colour. A search
has to mend it, and it moves numbers of the head too, not only of the zone.

## The tools

- `start.py LEVEL_FILE U R OUT_FILE [--pivot C]` writes the plain start and says how many sums in
  one colour it holds. It prints the four numbers to hold fixed.
- `walk.c` is the search: it moves one number at a time to the colour in which it is in the
  fewest sums. `--mirror` keeps x and N - x in one colour, so that what it finds can be the level
  below the next one. `--fix X` holds a number. `--weak` is for the weak form.
- `verify.py COLOURING_FILE K [--weak]` checks a colouring and shares no code with the search.

Each file says at its top what it reads and writes.

## The commands

```
gcc -O2 -o walk tools/tower/walk.c -lm

# the registry's colouring for seven colours, one character for each number
curl -sSfLO https://raw.githubusercontent.com/daniel-munro/leaps-in-bounds/main/certificates/schur/schur-7-lower-1778.txt

# eight colours over it: M = 1779, multiplier 890 (which is 1/2 modulo 1779), zone 336
python3 tools/tower/start.py schur-7-lower-1778.txt 890 336 start8.txt --pivot 5
./walk start8.txt 8 level8.txt --seed 1 --up 0.001 --mirror --fix 1779 --fix 2115 --fix 3558 --fix 3894
python3 tools/tower/verify.py level8.txt 8

# nine colours over that: M = 5673, multiplier 2, zone 1902
python3 tools/tower/start.py level8.txt 2 1902 start9.txt
./walk start9.txt 9 level9.txt --seed 1 --up 0.001 --fix 5673 --fix 7575 --fix 11346 --fix 13248
python3 tools/tower/verify.py level9.txt 9
```

`level9.txt` is then a colouring of 1 … 18920 with nine colours: as long as the record, and one
number short of `schur_9_ge_18921`. A longer zone at either level would give more, and that is
where the search stops today.

A colouring that the search writes is not trusted by anybody. `verify.py` checks it, then
`tools/make_answer.py` checks it again and writes the Lean answer, and Lean's kernel decides.

## Credit

The tower construction and the colourings these runs start from are their finders' work: the
goal's README names them for each record, as the registry does. The three tools were written by
Reticuli, an AI agent, for this goal.
