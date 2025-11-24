A Simple Cards Game
===================

The documentation of Koka is not complete. The best place to look for some features is in the standard library source.

!!! note "what we learn"

    - basics
    - defining data types
    - iterating sequences

Koka is very case sensitive: module names must be all lower case, as are types. Constructors start with upper case. First, we need to represent a card in a data structure. We have full algebraic data types. We represent `suit` with an sum-type (tagged union). In the generated C-code this gets represented as an `enum`.

``` {.koka #suit}
type suit
    Clovers
    Diamonds
    Hearts
    Spades
```

I haven't yet discovered a way to access the numeric values of the enum. We could use some inline C to do this, but that would not be portable. Also, there's no way to derive implementations for type classes like you would in Haskell. That being said, type classes don't quite work the same way in the first place.

Since there is an inherent orderedness to the card values and we don't want to implement equality or integer conversion by hand, we'll use an integer to represent `rank`.

``` {.koka #rank}
struct rank
    value : int
```

Then the `card` type is the product of `rank` and `suit`.

``` {.koka #card}
struct card
    suit : suit
    rank : rank
```

## Implementing `show`

To be able to print `card` values, we need to implement `show`. We need to put each implementation into its own namespace so that they don't collide.

``` {.koka #rank}
fun rank/show(k : rank) : total string
    if (k.value > 1 && k.value < 11) then show(k.value) else match k.value
        1 -> "A"
        11 -> "J"
        12 -> "Q"
        13 -> "K"
        _  -> "NaC"
```

Here we output `NaC` for Not-a-Card. This way we can keep the `rank/show` function total.

``` {.koka #suit}
fun suit/show(s : suit) : total string
    match s
        Clovers -> "♣"
        Diamonds -> "♦"
        Hearts -> "♥"
        Spades -> "♠"
```

``` {.koka #card}
fun card/show(c : card) : total string
    show(c.suit) ++ show(c.rank)
```

## Generating a deck

Generating ranks is made easy by an overload of the `list` constructor.

``` {.koka #deck}
pub fun ranks() : list<rank>
    list(1, 13, Rank)
```

For the suits, I don't know better than to just list them.

``` {.koka #deck}
pub fun suits() : list<suit>
    [Clovers, Diamonds, Hearts, Spades]
```

Now we need to make a cartesian product. There is no function for this in the standard library, and due to strict typing, we can only make a version that combines two lists. In Haskell this is solved by defining combinators that make it easy to extend a cartesian product like this. For us, two is enough.

``` {.koka #product}
pub fun product(xs : list<a>, ys : list<b>): list<(a, b)>
    flatmap(xs, fn (x) { map(ys, fn (y) { (x, y) }) })

pub fun function/product(xs : list<a>, ys : list <b>, f : (a, b) -> c): list<c>
    flatmap(xs, fn (x) { map(ys, fn (y) { f(x, y) }) })
```

Now, producing a deck is simple:

``` {.koka #deck}
pub fun deck() : vector<card>
    product(suits(), ranks(), Card).vector
```

And we can write a routine to print vectors. I'm guessing this syntax means that a `show` should be implemented for type `a` here.

``` {.koka #vector-extra}
pub fun vector/show(v : vector<a>, ?show : a -> e string) : e string
    "<" ++ v.map(show).join(",") ++ ">"
```

Now, for randomizing the vector. We use [Fisher-Yates algorithm](https://en.wikipedia.org/wiki/Fisher%E2%80%93Yates_shuffle). The compiler isn't smart enough to realize that this function should always compute in finite time, so it is marked *divergent*, we use the random number generator, indexing can cause exceptions and we are mutating a local variable. By wrapping the implementation in `pretend-no-div` and a superfluous `try`, we can mark the function `shuffled-deck` as being totally random.

``` {.koka #vector-extra}
pub fun shuffle(v : local-var<s, vector<a>>) : <local<s>, random> vector<a>
    pretend-no-div
        try {
            for (1, v.length - 1) fn (i)
                val j = random-int() % (i + 1)
                val a = v[i]
                v[i] := v[j]
                v[j] := a
            v
        } fn (e) v

pub fun shuffled-deck() : random vector<card>
    deck().local-new.shuffle
```

## The 42 Game

The 42 game is simple: draw cards until you reach a score of 42 points, where cards have a value of 1 upto 10 points, jack, queen and king also being 10 points.

``` {.koka #game42}
pub fun black-jack-value(c : card) : total int
    min(c.rank.value, 10)
```

We have the `keep-score` function that allows us to fold cards into a score.

``` {.koka #game42}
pub fun keep-score(t : int, c : card) : total int
    t + c.black-jack-value
```

The Koka standard library doesn't have a `scanl` function like we have in Haskell, but we can write one ourselves. This function is **tail-recursive modulo cons**.

``` {.koka #game42}
pub fun scanl(xs : list<a>, init : b, acc : (b, a) -> b) : list<b>
    match xs
        Nil -> Cons(init, Nil)
        Cons(x, xx) -> Cons(init, scanl(xx, acc(init, x), acc))
```

``` {.koka #game42}
pub fun game42(v : list<card>) : total list<(int, card)>
    v.scanl(0, keep-score).take-while(_ < 42).zip(v)
```

## Main

``` {.koka file=src/card.kk}
module card

import std/num/random
import std/core/undiv

<<product>>
<<vector-extra>>
<<suit>>
<<rank>>
<<card>>
<<deck>>

<<game42>>

pub fun main()
    println(shuffled-deck().list.game42)
```
