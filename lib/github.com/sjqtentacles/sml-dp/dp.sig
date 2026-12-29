(* dp.sig

   A small dynamic-programming toolkit in pure Standard ML: 0/1 knapsack,
   longest increasing subsequence, coin change (fewest coins and number of
   ways), matrix-chain multiplication, and (weighted) interval scheduling.

   Pure and deterministic: no FFI, threads, clock or randomness, so the same
   inputs always produce the same outputs under MLton and Poly/ML, as long as
   the result fits the default `int` (32 bits on MLton, 63 on Poly/ML). One that
   does not raises `Overflow`; `coinChangeCountInf` and `matrixChainInf` return
   `IntInf.int` and have no such limit. Indices are 0-based.

   Deliberately *out of scope*: longest common subsequence and edit distance.
   Those sequence-alignment DPs live in the separate `sml-diff` library and are
   intentionally not duplicated here. *)

signature DP =
sig
  (* Raised on an argument outside a function's domain. *)
  exception Invalid of string

  (* 0/1 knapsack. `items` are (weight, value) pairs; each may be taken at most
     once. Returns the maximum achievable value with total weight <= capacity.
     A negative capacity is treated as 0; a negative item weight raises
     `Invalid`. *)
  val knapsack : { capacity : int, items : (int * int) list } -> int
  (* Same, also returning the chosen 0-based item indices (ascending). When
     several optimal sets exist a single deterministic one is returned. *)
  val knapsackItems : { capacity : int, items : (int * int) list }
                      -> { value : int, chosen : int list }

  (* Longest strictly-increasing subsequence: its length, and one actual LIS
     (deterministic: the lexicographically-earliest by index). *)
  val lis    : int list -> int
  val lisSeq : int list -> int list

  (* Coin change with unlimited supply of each denomination.
     `coinChangeMin coins amount` = fewest coins summing to amount, or NONE if
     impossible (amount 0 -> SOME 0).
     `coinChangeCount coins amount` = number of distinct multisets of coins
     summing to amount (amount 0 -> 1). A denomination listed more than once
     counts once, and one that is not positive is skipped. Raises `Overflow` if
     the count does not fit an `int`; `coinChangeCountInf` never does. *)
  val coinChangeMin   : int list -> int -> int option
  val coinChangeCount : int list -> int -> int
  val coinChangeCountInf : int list -> int -> IntInf.int

  (* Matrix-chain multiplication. `dims` lists the dimensions p0..pn of n
     matrices A1..An where Ai is p(i-1) x p(i). Returns the minimum number of
     scalar multiplications. Fewer than 2 dimensions -> 0. Raises `Overflow`
     if that minimum does not fit an `int`; `matrixChainInf` never does. *)
  val matrixChain    : int list -> int
  val matrixChainInf : int list -> IntInf.int

  (* Weighted interval scheduling: maximum total weight of a set of pairwise
     non-overlapping intervals. Intervals are half-open [start, finish), so
     two are compatible iff one's finish <= the other's start. *)
  val weightedIntervalSchedule : { start : int, finish : int, weight : int } list -> int
  (* Unweighted activity selection: maximum number of pairwise non-overlapping
     intervals (start, finish), [start, finish) half-open. *)
  val maxNonOverlapping : (int * int) list -> int
end
