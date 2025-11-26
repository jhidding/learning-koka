A Simple Cards Game
===================

The documentation of Koka is not complete. The best place to look for some features is in the standard library source.

> [!NOTE]
> ### What we learn
>
> - basics
> - defining data types
> - working with lists

Koka is very case sensitive: module names must be all lower case, as are types. Constructors start with upper case. First, we need to represent a card in a data structure. We have full algebraic data types. We represent `suit` with an sum-type (tagged union). In the generated C-code this gets represented as an `enum`.

```koka
//| id: suit
type suit
    Clovers
    Diamonds
    Hearts
    Spades
```

I haven't yet discovered a way to access the numeric values of the enum. We could use some inline C to do this, but that would not be portable. Also, there's no way to derive implementations for type classes like you would in Haskell. That being said, type classes don't quite work the same way in the first place.

Since there is an inherent orderedness to the card values and we don't want to implement equality or integer conversion by hand, we'll use an integer to represent `rank`.

```koka
//| id: rank
struct rank
    value : int
```

Then the `card` type is the product of `rank` and `suit`.

```koka
//| id: card
struct card
    suit : suit
    rank : rank
```

## Implementing `show`

To be able to print `card` values, we need to implement `show`. We need to put each implementation into its own namespace so that they don't collide.

```koka
//| id: rank
fun rank/show(k : rank) : total string
    if (k.value > 1 && k.value < 11) then show(k.value) else match k.value
        1 -> "A"
        11 -> "J"
        12 -> "Q"
        13 -> "K"
        _  -> "NaC"
```

Here we output `NaC` for Not-a-Card. This way we can keep the `rank/show` function total.

```koka
//| id: suit
fun suit/show(s : suit) : total string
    match s
        Clovers -> "♣"
        Diamonds -> "♦"
        Hearts -> "♥"
        Spades -> "♠"
```

```koka
//| id: card
fun card/show(c : card) : total string
    show(c.suit) ++ show(c.rank)
```

## Generating a deck

Generating ranks is made easy by an overload of the `list` constructor.

```koka
//| id: deck
pub fun ranks() : list<rank>
    list(1, 13, Rank)
```

For the suits, I don't know better than to just list them.

```koka
//| id: deck
pub fun suits() : list<suit>
    [Clovers, Diamonds, Hearts, Spades]
```

Now we need to make a cartesian product. There is no function for this in the standard library, and due to strict typing, we can only make a version that combines two lists. In Haskell this is solved by defining combinators that make it easy to extend a cartesian product like this. For us, two is enough.

```koka
//| id: product
pub fun product(xs : list<a>, ys : list<b>): list<(a, b)>
    flatmap(xs, fn (x) { map(ys, fn (y) { (x, y) }) })

pub fun function/product(xs : list<a>, ys : list <b>, f : (a, b) -> c): list<c>
    flatmap(xs, fn (x) { map(ys, fn (y) { f(x, y) }) })
```

Now, producing a deck is simple:

```koka
//| id: deck
pub fun deck() : vector<card>
    product(suits(), ranks(), Card).vector
```

And we can write a routine to print vectors. I'm guessing this syntax means that a `show` should be implemented for type `a` here.

```koka
//| id: vector-extra
pub fun vector/show(v : vector<a>, ?show : a -> e string) : e string
    "<" ++ v.map(show).join(",") ++ ">"
```

Now, for randomizing the vector. We use [Fisher-Yates algorithm](https://en.wikipedia.org/wiki/Fisher%E2%80%93Yates_shuffle). The compiler isn't smart enough to realize that this function should always compute in finite time, so it is marked *divergent*, we use the random number generator, indexing can cause exceptions and we are mutating a local variable. By wrapping the implementation in `pretend-no-div` and a superfluous `try`, we can mark the function `shuffled-deck` as being totally random.

```koka
//| id: vector-extra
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

```koka
//| id: game42
pub fun black-jack-value(c : card) : total int
    min(c.rank.value, 10)
```

We have the `keep-score` function that allows us to fold cards into a score.

```koka
//| id: game42
pub fun keep-score(t : int, c : card) : total int
    t + c.black-jack-value
```

The Koka standard library doesn't have a `scanl` function like we have in Haskell, but we can write one ourselves. This function is **tail-recursive modulo cons**. That means that the recursive function below will be rewritten by the compiler in terms of an efficient loop.

```koka
//| id: game42
pub fun scanl(xs : list<a>, init : b, acc : (b, a) -> b) : list<b>
    match xs
        Nil -> Cons(init, Nil)
        Cons(x, xx) -> Cons(init, scanl(xx, acc(init, x), acc))
```

Inspecting the generated code (using `koka --showc`), we can see that this indeed the case. Redacted output:

```c
kk_std_core_types__list kk_src_card__trmc_scanl(
    kk_std_core_types__list xs,
    kk_box_t init,
    kk_function_t acc,
    kk_std_core_types__cctx _acc,
    kk_context_t* _ctx) {
    /* forall<a,b> (xs : list<a>, init : b, acc : (b, a) -> b, ctx<list<b>>) -> list<b> */ 
  kk__tailcall: ;
  if (kk_std_core_types__is_Nil(xs, _ctx)) {
    // snip! ...
    return kk_std_core_types__list_unbox(_x_x534, KK_OWNED, _ctx);
  }
  { // snip! ...
    xs = xx;
    init = _x_x539;
    _acc = _x_x541;
    goto kk__tailcall;
  }
}
```

The structure is what we expect: a base case with an early return, followed by a loop. We see that the arguments are replaced with updated versions at the end of the loop, and we jump back to the beginning of the function.

```koka
//| id: game42
pub fun game42(v : list<card>) : total list<(int, card)>
    v.scanl(0, keep-score).take-while(_ < 42).zip(v)
```

## Main

```koka
//| file: src/card.kk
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
    shuffled-deck().list.game42.println
```
