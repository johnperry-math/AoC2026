# Advent of Code 2026 in Ada

[<img src="ada_logo.svg" width="200">](ada_logo.svg)

Because 8-9 years (out-of-order, concurrently working) of pain and suffering aren't enough. 😁
Bad weather has prevented planes from flying to, from, and around the North Pole,
so they're getting low on supplies. Your task is to help them with that.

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
  * 💎 [Day 10: Icy Expanse](#-day-10-icy-expanse)
  * 🏗️ [Day 11: Sprawling Warehouse](#️-day-11-sprawling-warehouse)
  * ₪ [Day 12: Unfathomable Workshop](#-day-12-unfathomable-workshop)

## Problems in order of appearance

### 🏚️ Day 1: Dusty Shed

You're taking a giant Christmas train around the North Pole
in order to pick up all the supplies you'll need.
The elves need to load six types of things onto the train,
and it will not surprise you to learn that
they've lost the inventory management system.

(The problem puts this a little more delicately by using the passive voice:
"those records seem to **have been lost**".
Not even Santa's elves accept responsibility for mistakes anymore.)

In part 1, you identify the three IDs that appear the most often
in the list of container ID numbers.

In part 2, you identify the three IDs that appear least often.

#### Experience

Nothing remarkable.

### 🌩️ Day 2: Fulminating Farmland

You meet a robot that is following a set of instructions
to visit colorful waypoints.

In part 1, you determine how far the robot would travel.

In part 2, you realize that the robot won't travel as far as needed,
so you reprogram the robot in such a way as to make it travel
as far as possible.

#### Experience

I tried to implement Part 2 in a clever way that I later learned
some other people had also tried.
However, it gave me the wrong answer on the examples,
so I didn't bother on the puzzle.
I'm not sure what I did wrong; perhaps that approach doesn't work in general.

What I ended up doing was sorting the list of instructions in such a way
that they were in a distance-maximizing order.
Then I just reran Part 1's solution on the input. It worked great.

### 🌫️ Day 3: Foggy Forest

The elves are collecting petrichor from a forest.
Trees are often planted in a square grid.
The elves want you to identify all such grids.

In part 1, you identify the number of squares.

In part 2, you identify the number of squares, including
those that have been rotated.

#### Unusual tools

I used a sorter make sure trees I'd discovered had a canonical representation
before putting them into a set.
Otherwise my approach is fairly brute force;
more elegant solutions are described out there, and
they are perfectly understandable.

#### Experience

I found this more intimidating than it turned out to be.

### 𝄃𝄃𝄂𝄂𝄀𝄁𝄃𝄂𝄂𝄃 Day 4: Perilous Pier

Bad weather has smeared (?) the shipping barcodes of containers along the pier.

In part 1, you try to repair illegible colors on barcodes in such a way as to
minimize the number of required instructions.

In part 2, it turns out that the barcodes were really one long barcode,
and you need to repeat the process.

#### Experience

I found it intimidating until I played with it by hand.
The solution basically creates successively larger windows,
sliding them across the barcode while assigning unknowns to match the text.
When two assignments would clash, it rejects the size and tries the next one.
The first one that makes it all the way across wins.

### 🏭 Day 5: Rythmic Factory

The alliteration falls apart. 😭

The elves want to know how many commands their fancy microwave will accept.
The commands are a bit strange: aside from pressing digits,
you can multiply the value by a digit, divide by a digit,
replace all instances of one digit by another,
convert the number to octal representation, and backspace the last digit away.

In part 1, you count the commands possible with at most three button presses.

In part 2, you count the commands possible with at most four button presses.

#### Unusual tools

* I had to define an extra-large range of numbers.
  I probably went too large at 64 bits, but the usual Ada type was too small.
* I used the optional `Base` argument of `Integer_IO.Put` to get octal.
* When parsing the input I usually looked only at the first character,
  since the instructions can almost always be distinguished that way.
  The only exceptions are pressing a digit and and replacement,
  but they can be distinguished immediately from the second character.
* Breadth-first search worked for me on this.

### 🛬 Day 6: Obscured Airfield

An airfield's lighting systems is all tangled up, and
you have to help untangle it.
The system comes with instructions that make it easy to identify
which lights are at the corners (only two connections),
which are along the edges (three connections),
and which are in the interior (four connections).

In part 1, you identify the light in the middle of the grid.

In part 2, you idenfity the coordinates of the light with ID 2026.

#### Experience

I implemented a recursive fill-the-grid algorithm for Part 1
that was clearly wrong for at least some things that were not in the center,
because I tried using it again in Part 2 and it failed.

While trying to work out what I'd done wrong, I realized I could implement
a different fill-the-grid algorithm that
* first filled the top row,
* then proceeded down from the top, left-to-right on each row,
  using information from the lights above and to the left.

#### Update, several days after finishing

I revisited the recursive fill-the-grid algorithm and found an easy fix! 😁

### 🌋 Day 7: Lava Flows

The elves need you to find a barrel of quantum uncertainty,
but thy forgot to bring the shovel.
One of them did at least bring instructions to find a backup shovel.
The instructions have the forms:
* `A` is at position _x_, _y_ (where _x_ and _y_ are given as integers);
* `A` is between `B` and `C`, and
* `A` is offset _x_, _y_ from `B` (where _x_ and _y_ are given as integers).

In part 1, you find the spot labeled `SHOVEL`, which has the shovel.

In part 2, you find the spot labeled `X`, which has the barrel.

#### Unusual tools _and_ experience

Most of the people who solved this -- quickly, at least --
were smart enough to recognize it as a system of linear equations in disguise
and solved for it that way.
(It's an underdetermined system, but `SHOVEL` and `X` are still solvable.)

The rest of us -- including at least one PhD in mathematics 😳 --
did not recognize that, and tried the brute force approach.
That, of course, did not succeed, so we analyed the input and
noticed that it was absolute trash: very often, a location shows up
with different names in different instructions.
This becomes evident when you see that point `A` is between points `B` and `C`
and point `A'` is _also_ between points `B` and `C`.

So, you can solve it by ~~rewriting the~~ adding instructions
every time you discover one of these "inadvertent" mistakes.
The new instructions identify two locations as the same.

However, a dirty trick gets in the way of this:
one rewriting involves noticing a "parallelogram", something like this diagram,
where `A` is between `B` and `C`, `X` is between `Y` and `Z`,
`B` if offset _x_, _y_ from `Y`, and
`C` is offset _the same_ _x_, _y_ from `Z`:
```text
B--------A--------C
 \                 \
  \                 \
   \                 \
    Y--------X--------Z
```
In this case, `A` is also offset _the same_ _x_, _y_ from `X`.
The underdetermined nature of the system of linear equations means
you can (and will!) have situations where you never learn
the locations of `B`, `C`, `Y`, or `Z`, but you do learn `X`, and
thus you can infer `A`.

### 🔑 Day 8: Word Pass

The puzzle describes its scenario far more entertainingly
than I could hope to do:

> To access the facility, you need to know a special word which acts as the password for the pass. The pass password word used to be too easy to guess, so now the Elves instead generate it anticryptographically from a seed and some parameters (your puzzle input). Once generated, you can pass the pass password word challenge by passing the pass password word to the pass facility warden.

That repetiton of "pass" and "word" is deliberate and in harmony
with the puzzle itself, as the system used to generate passwords
essentially does something like this, only palindromically.

In part 1, you determine the password by applying the rules,
the generating the password at a certain location.

In part 2, you learn that the location is much larger --
far too far away for you to determine by brute force, of course --
and have to find the password anyway.

#### Experience / Unusual tools

This problem punished me. I thought it wanted modular arithmetic,
and I was wrong.
I gave up and read the solutions at the Reddit page, and was pained to see
how close I had come in my explorations: I had correctly noticed that
the solution grew according to the triangular numbers (i.e., _n_ (_n_ + 1) / 2)
and I had even solved it with the quadratic equation in order to find
where one group of characters originated from another.

Somehow it never occurred to me that that approach
would successfully give me the answer when applied recursively.
Once I saw that, however, I worked out the approach on my own.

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

### 💎 Day 10: Icy Expanse

A frozen lake. Robots harvesting time crystals. No one really knows why. (Really, that's what the puzzle says.)

When robots in one region harvest their crystals,
robots in other regions have to go to shelter.

In part 1, you determine the shortest sequence of commands that
sends the robots in each region to their shelters.

In part 2, you learn that the robots act on commands
not individually but simultaneously,
so you have to rework the instructions.

#### Unusual tools

* I had to use A* for part 2. I can't remember the last time I had to do that.
* Stupidity. I kept implementing things incorrectly, over and over and over.

#### Experience

See the second item under **Unusual tools**.
It's not a hard problem, and if I hadn't been distracted
then I might have knocked it out much more quickly,
especially Part 1.

### 🏗️ Day 11: Sprawling Warehouse

You need to grab the official North Pole hard copy of π.
Aside from the fact that you have to obtain it,
ot has absolutely nothing to do with these puzzles or this Advent of Code.
Whatevs, as the kiddies say -- or used to, and will one day again -- or ought to.

To find the hard copy -- the ordinary computer has broken down due to
a series of improbable events --
you are given a copy of the logistics software that was written for
a very primitive computer.

In part 1, you input the item number 2026 to learn what the location should be.

In part 2, you head to that location and discover not the number π
but a manual (surprise, surprise, and what a coincidence, eh?) that
tells you the software takes as input **not** the item number
but rather the location.
Since you know the item number but not the location,
you'll have to reverse engineer it.

#### Unusual tools

Intervals! It turns out when you play with the input even a little that
the numbers are almost all consecutive.

#### Experience

I ❤️ 💖 ❤️ this kind of problem, so to encounter it on day 11 was just great.

### ₪ Day 12: Unfathomable Workshop

You finally pull into the final station, but you have to carry the supplies
across the warehouse.
It's a ridiculously large warehouse, so large that it's defined recursively.

In part 1, you determine the minimum number of steps necessary
to get from the left-hand side of the warehouse to the right-hand side.
It's... frighteningly large.

Part 2 is the usual end-of-event freebie.

#### Unusual tools

* A lot of explorations by hand.
* I guess I'm using Dijkstra's algorithm, or something similar to it,
  because I switch immediately from the maze definition of the graph to
  a definition in terms of paths from one edge to another.

#### Experience

I'm rather pleased that I figured out how to solve it very quickly,
but implementing it was a bear.
Maybe it's because I'm getting over a cold, but I just didn't have
that much fun with this puzzle.
I kept thinking about it, working on it a little, then walking away,
which is **very** unusual for me -- normally I can't walk away from a puzzle.