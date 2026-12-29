# sml-dp

[![CI](https://github.com/sjqtentacles/sml-dp/actions/workflows/ci.yml/badge.svg)](https://github.com/sjqtentacles/sml-dp/actions/workflows/ci.yml)

A small dynamic-programming toolkit in pure Standard ML: 0/1 knapsack, longest
increasing subsequence, coin change (fewest coins and number of ways),
matrix-chain multiplication, and (weighted) interval scheduling.

No dependencies, no FFI, no threads, no clock, no randomness: the same inputs
always produce the same outputs under **MLton** and **Poly/ML**, as long as the
result fits the default `int` (32 bits on MLton, 63 on Poly/ML). A larger result
raises `Overflow`; `coinChangeCountInf` and `matrixChainInf` return `IntInf.int`
instead. Indices are 0-based.

- **`knapsack` / `knapsackItems`** — 0/1 knapsack, value only or with the
  chosen item indices.
- **`lis` / `lisSeq`** — longest strictly-increasing subsequence: its length
  and one actual subsequence.
- **`coinChangeMin` / `coinChangeCount`** — fewest coins (or `NONE`) and the
  number of distinct coin multisets for a target (`coinChangeCountInf` for
  counts that do not fit an `int`).
- **`matrixChain`** — minimum scalar multiplications for a matrix product
  (`matrixChainInf` for costs that do not fit an `int`).
- **`weightedIntervalSchedule` / `maxNonOverlapping`** — interval scheduling
  DPs (max weight, and max count).

### Scope note

This library covers the combinatorial-optimization DPs above. Sequence
alignment — **longest common subsequence** and **edit distance** — is
deliberately *excluded*; those live in the separate
[`sml-diff`](https://github.com/sjqtentacles/sml-diff) library and are not
duplicated here.

## API

```sml
structure Dp : sig
  exception Invalid of string
  val knapsack      : { capacity : int, items : (int * int) list } -> int
  val knapsackItems : { capacity : int, items : (int * int) list }
                      -> { value : int, chosen : int list }
  val lis    : int list -> int
  val lisSeq : int list -> int list
  val coinChangeMin   : int list -> int -> int option
  val coinChangeCount : int list -> int -> int
  val coinChangeCountInf : int list -> int -> IntInf.int
  val matrixChain    : int list -> int
  val matrixChainInf : int list -> IntInf.int
  val weightedIntervalSchedule : { start : int, finish : int, weight : int } list -> int
  val maxNonOverlapping : (int * int) list -> int
end
```

Knapsack `items` are `(weight, value)` pairs, and a negative weight raises
`Invalid`; intervals are half-open
`[start, finish)`, so two are compatible iff one's finish `<=` the other's
start. `matrixChain dims` takes dimensions `p0..pn` for matrices `A1..An` with
`Ai : p(i-1) x p(i)`.

## Example

```sml
val 220 = Dp.knapsack { capacity = 50, items = [(10,60),(20,100),(30,120)] }
val { value = 220, chosen = [1,2] } =
      Dp.knapsackItems { capacity = 50, items = [(10,60),(20,100),(30,120)] }

val 4         = Dp.lis [10,9,2,5,3,7,101,18]
val [2,5,7,101] = Dp.lisSeq [10,9,2,5,3,7,101,18]

val SOME 3 = Dp.coinChangeMin [1,2,5] 11
val 4      = Dp.coinChangeCount [1,2,5] 5
val 26000  = Dp.matrixChain [40,20,30,10,30]
```

Running [`examples/demo.sml`](examples/demo.sml) with `make example` prints:

```
0/1 knapsack (capacity 50, items (w,v) = [(10,60),(20,100),(30,120)]):
  best value   = 220
  chosen items = [1,2]

Longest increasing subsequence of [10,9,2,5,3,7,101,18]:
  length = 4
  one LIS = [2,5,7,101]

Coin change with denominations [1,2,5]:
  fewest coins for 11 = 3
  ways to make 5      = 4

Matrix-chain multiplication of dims [40,20,30,10,30]:
  min scalar multiplications = 26000

Weighted interval scheduling:
  max total weight = 14
```

## Build & test

Requires [MLton](http://mlton.org/) and/or [Poly/ML](https://polyml.org/).

```sh
make test        # build + run the suite under MLton
make test-poly   # run the suite under Poly/ML
make all-tests   # both
make example     # build + run the demo
make clean
```

## Installing with smlpkg

```sh
smlpkg add github.com/sjqtentacles/sml-dp
smlpkg sync
```

Reference `lib/github.com/sjqtentacles/sml-dp/dp.mlb` from your own `.mlb`
(MLton / MLKit), or feed `sources.mlb` to `tools/polybuild` (Poly/ML).

## Layout

```
sml.pkg                                       smlpkg manifest
Makefile                                      MLton + Poly/ML targets
.github/workflows/ci.yml                      CI: MLton + Poly/ML
lib/github.com/sjqtentacles/sml-dp/
  dp.sig         DP signature
  dp.sml         knapsack / LIS / coin change / matrix chain / scheduling
  sources.mlb    ordered source list
  dp.mlb         public basis
examples/
  demo.sml       toolkit walkthrough
test/
  harness.sml    shared assertion harness
  test.sml       textbook reference vectors + properties (91 checks)
  entry.sml / main.sml
tools/polybuild  Poly/ML build wrapper
```

## Tests

91 deterministic checks against canonical textbook instances: knapsack
capacity 50 over `[(10,60),(20,100),(30,120)]` → 220 (items `[1,2]`); LIS of
`[10,9,2,5,3,7,101,18]` → 4 (`[2,5,7,101]`); `coinChangeMin [1,2,5] 11` → 3;
`coinChangeCount [1,2,5] 5` → 4; `matrixChain [40,20,30,10,30]` → 26000; plus
weighted interval scheduling and activity selection. Reconstructed knapsack
sets and LIS subsequences are verified against their reported optima (subset
weights within capacity, subsequence strictly increasing). Run `make
all-tests` to verify identical output under both compilers.

## License

MIT. See [LICENSE](LICENSE).
