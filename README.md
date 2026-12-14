# Advent of Code 2026 in Ada

[<img src="ada_logo.svg" width="200">](ada_logo.svg)

Because 8-9 years (out-of-order, concurrently working) of pain and suffering aren't enough. 😁
Bad weather has prevented planes from flying to, from, and around the North Pole,
so they're getting low on supplies. Your task is to help them with that.

We're back to alliterative titles this year!

* Problems in order of appearance
  * 🏚️ [Day 1: Dusty Shed](#day-1-dusty-shed)
  * 🌩️ [Day 2: Fulminating Farmland](#️-day-2-fulminating-farmland)
  * 🌫️ [Day 3: Foggy Forest](#️-day-3-foggy-forest)
  * 𝄃𝄃𝄂𝄂𝄀𝄁𝄃𝄂𝄂𝄃 [Day 4: Perilous Pier](#-day-4-perilous-pier)
  * 🏭 [Day 5: Rythmic Factory](#-day-5-rythmic-factory)
  * 🛬 [Day 6: Obscured Airfield](#-day-6-obscured-airfield)
  * 🌋 [Day 7: Lava Flows](#-day-7-lava-flows)
  * 🔑 [Day 8: Word Pass](#-day-8-word-pass)
  * ➿ [Day 9: Peaceful Parlor](#-day-9-peaceful-parlor)

## Problems in order of appearance

### 🏚️ Day 1: Dusty Shed

Solved but not yet summarized, sorry!

### 🌩️ Day 2: Fulminating Farmland

Solved but not yet summarized, sorry!

### 🌫️ Day 3: Foggy Forest

Solved but not yet summarized, sorry!

### 𝄃𝄃𝄂𝄂𝄀𝄁𝄃𝄂𝄂𝄃 Day 4: Perilous Pier

Solved but not yet summarized, sorry!

### 🏭 Day 5: Rythmic Factory

The alliteration falls apart. 😭

Solved but not yet summarized, sorry!

### 🛬 Day 6: Obscured Airfield

Solved but not yet summarized, sorry!

### 🌋 Day 7: Lava Flows

Solved but not yet summarized, sorry!

### 🔑 Day 8: Word Pass

Solved but not yet summarized, sorry!

### ➿ Day 9: Peaceful Parlor

You stop at an ice cream shop -- not to reward you for your hard work, no.
Rather, the elves want ice cream.

You read that right: the elves, year after year after year
the root of all our miseries, who do nothing but make our lives harder, **who even ask us not to solve these puzzles with AI
while making them so hard that even the most die-hard veteran of the Butlerian Jihad
would concede that a thinking machine is looking right darn sexy right now**
-- _those_ elves want some ice cream.

It will not surprise you to learn that the soft serve machine is broken
on account of a printed circuit board assembled from tiles,
many of which are damaged.

Guess what you're doing in this puzzle. That's right!

In part 1, you repair only those tiles that can be restored based solely on their immediate neighbors.

In part 2, you determine which additional tiles can be restored in such a way
as to make the entire board a single connected circuit.

#### My solution

##### Preamble

The [Reddit solutions page](https://www.reddit.com/r/adventofcode/comments/1yghwul/2026_day_9_solutions/)
is full of people who solved it in a matter of hours, or even minutes, in 50-200 lines.

It took me **16 1/2 hours**, staying up all night in the process.
The result involves 2 support packages and one main procedure,
totaling something akin to 1200 lines of code.
Maybe I should feel shame, but I don't.

No, I'm inordinately proud of this solution.
It's **mine**, it **works**, it's **quick** (relatively), and best of all **it makes sense**.
That's important, because I found most of the Reddit explanations incoherent.
That probably says more about my congitive ability at that time than their didactic skills,
but the one **big** take away
is that I didn't see anyone else take this approach.
Of course, I could be blind. After all, it did take me 16 1/2 hours to solve this...

##### Solution

**Part 1** is pretty straightforward.

Granted, it took me 5 hours, in part because I code as slow as molasses in winter,
and in part because got all fancy with my types, but:
1. in years past, I've struggled to craft `case` statements for these "fill-the-maze" kinds of puzzles,
   and I was **not** doing that again;

   and
2. in my world, this is a thing of beauty:
```ada
   type Direction is (Above, Below, Left, Right);
   --  directions that current can flow

   Opposite : constant array (Direction) of Direction :=
     [Above => Below, Below => Above, Left => Right, Right => Left];
   --  convenience constant to obtain the opposite of a direction

   Dir_Offset : constant array (Direction) of Offset :=
     [Above => (-1, 0), Below => (1, 0), Left => (0, -1), Right => (0, 1)];
   --  convenience constant for the offsets corresponding to each Direction

   type Channel is array (1 .. 2) of Direction;
   --  a tile channels current in two directions

   Tile_Channels : constant array (Desirable_Tile) of Channel :=
     [Vertical    => [Above, Below],
      Horizontal  => [Left, Right],
      Above_Left  => [Above, Left],
      Above_Right => [Above, Right],
      Below_Left  => [Below, Left],
      Below_Right => [Below, Right]];
   --  convenience constant for the two directions that
   --  the index tile carries current
```

It paid off, too! Normally these problems give me the worst headaches
where I get the wrong answer, check and recheck everything, get the wrong answer again,
then finally give up, download someone else's solution, and compare things step by step.

This year I got things right **the first time**.
Using the type system to make the tests look more like reasoning in English
really helped!

(Okay okay, yes, I did get part 1 wrong the first time, but that was because
I somehow forgot to pass the _filled_ board to the `Price` function, isntead
I passing the _original_ board **even though I already had the filled board.**
Things like this are why 😨 despair 😱 is a recurrent theme in my Advent of Code experiences.)

**Part 2** should be straightforward, but you have to be a bit careful.
My approach:
1. Divide and conquer.
2. Merge and prune.

Some details:
1. After you solve Part 1, the board should have many small regions of damaged tiles.
2. Solve each of those regions.
   * My approach was to find a minimal sub-board whose edges were all good tiles
     or on the border, then solve those.
   * Keep **all** the solutions that do not form a cycle _on the region you just solved_.
     Don't bother checking for cycles that start from tiles outside that region.
3. Try all combinations of one partial solution from each region.

Now, that looks as if the combinatorial complexity will cause more damage than
[Wile E. Coyote left to his own devices with a box of dynamite](https://www.youtube.com/watch?v=BQzPw3GVO8g&pp=ygUcd2lsZSBlIGNveW90ZSBkeW5hbWl0ZSB0cmFpbg%3D%3D),
and you're right!
...if you take the wrong approach to reducing it.
Don't ask how I know.

However, a relatively simple approach reduces it quite efficiently --
or relatively so, at any rate:
* Start from any damaged region. Retain all its partial solutions.
* Recursively from there,
  * Move to another, unconsidered damaged region.
  * Combine each of its partial solutions with each incomplete global solution you've retained so far.
  * If you're at the final damaged region,
    retain only the one solution that forms a single connected circuit...
  * ...otherwise, retain only those partial solutions that do not introduce a cycle
  **starting from the region you just repaired**.

    (You can also check every starting position on the board if you like,
    but that takes a lot longer for no additional benefit. Don't ask how i know.)

That's it!

#### Postscript

The puzzle title ("Peaceful Parlor") is a bald-faced lie if ever I saw one!
I lost more and more peace of mind as the puzzle progressed.
As someone once said -- or ought to have:
> There's a fine line between perseverance and madness,
> and I have crossed that line so many times
> and so familiarized myself with the territory on both sides
> that I do believe I can no longer tell the difference.

Make of that what you will.