// ~/~ begin <<docs/card-game.md#src/card.kk>>[init]
module card

import std/num/random
import std/core/undiv

// ~/~ begin <<docs/card-game.md#product>>[init]
pub fun product(xs : list<a>, ys : list<b>): list<(a, b)>
    flatmap(xs, fn (x) { map(ys, fn (y) { (x, y) }) })

pub fun function/product(xs : list<a>, ys : list <b>, f : (a, b) -> c): list<c>
    flatmap(xs, fn (x) { map(ys, fn (y) { f(x, y) }) })
// ~/~ end
// ~/~ begin <<docs/card-game.md#vector-extra>>[init]
pub fun vector/show(v : vector<a>, ?show : a -> e string) : e string
    "<" ++ v.map(show).join(",") ++ ">"
// ~/~ end
// ~/~ begin <<docs/card-game.md#vector-extra>>[1]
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
// ~/~ end
// ~/~ begin <<docs/card-game.md#suit>>[init]
type suit
    Clovers
    Diamonds
    Hearts
    Spades
// ~/~ end
// ~/~ begin <<docs/card-game.md#suit>>[1]
fun suit/show(s : suit) : total string
    match s
        Clovers -> "♣"
        Diamonds -> "♦"
        Hearts -> "♥"
        Spades -> "♠"
// ~/~ end
// ~/~ begin <<docs/card-game.md#rank>>[init]
struct rank
    value : int
// ~/~ end
// ~/~ begin <<docs/card-game.md#rank>>[1]
fun rank/show(k : rank) : total string
    if (k.value > 1 && k.value < 11) then show(k.value) else match k.value
        1 -> "A"
        11 -> "J"
        12 -> "Q"
        13 -> "K"
        _  -> "NaC"
// ~/~ end
// ~/~ begin <<docs/card-game.md#card>>[init]
struct card
    suit : suit
    rank : rank
// ~/~ end
// ~/~ begin <<docs/card-game.md#card>>[1]
fun card/show(c : card) : total string
    show(c.suit) ++ show(c.rank)
// ~/~ end
// ~/~ begin <<docs/card-game.md#deck>>[init]
pub fun ranks() : list<rank>
    list(1, 13, Rank)
// ~/~ end
// ~/~ begin <<docs/card-game.md#deck>>[1]
pub fun suits() : list<suit>
    [Clovers, Diamonds, Hearts, Spades]
// ~/~ end
// ~/~ begin <<docs/card-game.md#deck>>[2]
pub fun deck() : vector<card>
    product(suits(), ranks(), Card).vector
// ~/~ end

// ~/~ begin <<docs/card-game.md#game42>>[init]
pub fun black-jack-value(c : card) : total int
    min(c.rank.value, 10)
// ~/~ end
// ~/~ begin <<docs/card-game.md#game42>>[1]
pub fun keep-score(t : int, c : card) : total int
    t + c.black-jack-value
// ~/~ end
// ~/~ begin <<docs/card-game.md#game42>>[2]
pub fun scanl(xs : list<a>, init : b, acc : (b, a) -> b) : list<b>
    match xs
        Nil -> Cons(init, Nil)
        Cons(x, xx) -> Cons(init, scanl(xx, acc(init, x), acc))
// ~/~ end
// ~/~ begin <<docs/card-game.md#game42>>[3]
pub fun game42(v : list<card>) : total list<(int, card)>
    v.scanl(0, keep-score).take-while(_ < 42).zip(v)
// ~/~ end

pub fun main()
    println(shuffled-deck().list.game42)
// ~/~ end
