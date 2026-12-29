(* dp.sml - a small dynamic-programming toolkit.

   Internally array-backed DP tables; everything is hidden behind the sealed
   structure so each public function is a pure value producing byte-identical
   results on MLton and Poly/ML. *)

structure Dp :> DP =
struct

  exception Invalid of string

  (* ---------------------------------------------------------------- *)
  (* 0/1 knapsack                                                      *)
  (* ---------------------------------------------------------------- *)
  fun knapsackItems { capacity, items } =
    let
      val arr = Vector.fromList items
      val n = Vector.length arr
      val () = if List.exists (fn (w, _) => w < 0) items
               then raise Invalid "knapsack: negative item weight" else ()
      val cap = if capacity < 0 then 0 else capacity
      (* dp.(i).(w): best value using the first i items within weight w *)
      val dp = Array.tabulate (n + 1, fn _ => Array.array (cap + 1, 0))
      fun row i = Array.sub (dp, i)
      fun fill i =
        if i > n then ()
        else
          let
            val (wi, vi) = Vector.sub (arr, i - 1)
            val prev = row (i - 1) and cur = row i
            fun col w =
              if w > cap then ()
              else
                (if wi <= w
                 then Array.update (cur, w,
                        Int.max (Array.sub (prev, w), Array.sub (prev, w - wi) + vi))
                 else Array.update (cur, w, Array.sub (prev, w));
                 col (w + 1))
          in col 0; fill (i + 1) end
      val () = if n >= 1 then fill 1 else ()
      val value = Array.sub (row n, cap)
      (* reconstruct, preferring to take higher-index items on ties *)
      fun back (i, w, acc) =
        if i = 0 then acc
        else
          let val (wi, vi) = Vector.sub (arr, i - 1)
          in
            if wi <= w andalso Array.sub (row i, w) = Array.sub (row (i - 1), w - wi) + vi
            then back (i - 1, w - wi, (i - 1) :: acc)
            else back (i - 1, w, acc)
          end
    in { value = value, chosen = back (n, cap, []) } end

  fun knapsack args = #value (knapsackItems args)

  (* ---------------------------------------------------------------- *)
  (* Longest increasing subsequence (strict), O(n^2) with reconstruct *)
  (* ---------------------------------------------------------------- *)
  fun lisSeq xs =
    let
      val a = Vector.fromList xs
      val n = Vector.length a
    in
      if n = 0 then []
      else
        let
          val dp = Array.array (n, 1)        (* LIS length ending at i *)
          val par = Array.array (n, ~1)
          fun consider i =
            if i >= n then ()
            else
              let
                fun scan j =
                  if j >= i then ()
                  else
                    (if Vector.sub (a, j) < Vector.sub (a, i)
                        andalso Array.sub (dp, j) + 1 > Array.sub (dp, i)
                     then (Array.update (dp, i, Array.sub (dp, j) + 1);
                           Array.update (par, i, j))
                     else ();
                     scan (j + 1))
              in scan 0; consider (i + 1) end
          val () = consider 1
          (* earliest index achieving the max length *)
          fun best (i, bi, bl) =
            if i >= n then bi
            else if Array.sub (dp, i) > bl then best (i + 1, i, Array.sub (dp, i))
            else best (i + 1, bi, bl)
          val endIdx = best (1, 0, Array.sub (dp, 0))
          fun rebuild (i, acc) =
            if i = ~1 then acc
            else rebuild (Array.sub (par, i), Vector.sub (a, i) :: acc)
        in rebuild (endIdx, []) end
    end

  fun lis xs = List.length (lisSeq xs)

  (* ---------------------------------------------------------------- *)
  (* Coin change                                                       *)
  (* ---------------------------------------------------------------- *)
  fun coinChangeMin coins amount =
    if amount < 0 then NONE
    else
      let
        val inf = amount + 1   (* more than any feasible coin count *)
        val dp = Array.array (amount + 1, inf)
        val () = Array.update (dp, 0, 0)
        fun fill a =
          if a > amount then ()
          else
            let
              fun tryCoin (c, best) =
                if c <= a andalso c > 0 andalso Array.sub (dp, a - c) + 1 < best
                then Array.sub (dp, a - c) + 1 else best
              val v = List.foldl tryCoin inf coins
            in Array.update (dp, a, v); fill (a + 1) end
        val () = fill 1
        val r = Array.sub (dp, amount)
      in if r >= inf then NONE else SOME r end

  (* The counts are IntInf.int throughout: they can outgrow a 32-bit int, even
     at an amount below the target whose own count is small. *)
  fun coinChangeCountInf coins amount : IntInf.int =
    if amount < 0 then 0
    else
      let
        val ways = Array.array (amount + 1, 0 : IntInf.int)
        val () = Array.update (ways, 0, 1)
        fun useCoin c =
          if c <= 0 then ()
          else
            let fun fill a =
                  if a > amount then ()
                  else (Array.update (ways, a, Array.sub (ways, a) + Array.sub (ways, a - c));
                        fill (a + 1))
            in fill c end
        (* a denomination listed twice is still one kind of coin *)
        fun distinct ([], seen) = List.rev seen
          | distinct (c :: cs, seen) =
              distinct (cs, if List.exists (fn s => s = c) seen then seen else c :: seen)
        val () = List.app useCoin (distinct (coins, []))
      in Array.sub (ways, amount) end

  fun coinChangeCount coins amount = IntInf.toInt (coinChangeCountInf coins amount)

  (* ---------------------------------------------------------------- *)
  (* Matrix-chain multiplication                                       *)
  (* ---------------------------------------------------------------- *)
  (* Costs are IntInf.int: a split that is not the best one can cost more than
     a 32-bit int holds even when the minimum fits. *)
  fun matrixChainInf dims : IntInf.int =
    let
      val p = Vector.fromList (List.map IntInf.fromInt dims)
      val len = Vector.length p
      val n = len - 1   (* number of matrices *)
    in
      if n < 2 then 0
      else
        let
          (* m.(i).(j) for 1<=i<=j<=n, min cost to multiply Ai..Aj *)
          val m = Array.tabulate (n + 1, fn _ => Array.array (n + 1, 0 : IntInf.int))
          fun cell i j = Array.sub (Array.sub (m, i), j)
          fun setCell i j v = Array.update (Array.sub (m, i), j, v)
          fun byLen l =
            if l > n then ()
            else
              let
                fun byStart i =
                  if i > n - l + 1 then ()
                  else
                    let
                      val j = i + l - 1
                      fun cost k =
                        cell i k + cell (k + 1) j
                        + Vector.sub (p, i - 1) * Vector.sub (p, k) * Vector.sub (p, j)
                      fun split (k, best) =
                        if k >= j then best
                        else split (k + 1, IntInf.min (best, cost k))
                    in setCell i j (split (i + 1, cost i)); byStart (i + 1) end
              in byStart 1; byLen (l + 1) end
          val () = byLen 2
        in cell 1 n end
    end

  fun matrixChain dims = IntInf.toInt (matrixChainInf dims)

  (* ---------------------------------------------------------------- *)
  (* (Weighted) interval scheduling                                    *)
  (* ---------------------------------------------------------------- *)
  fun mergeSort cmp xs =
    let
      fun merge ([], ys) = ys
        | merge (xs, []) = xs
        | merge (x :: xs, y :: ys) =
            if cmp (x, y) = GREATER then y :: merge (x :: xs, ys)
            else x :: merge (xs, y :: ys)
      fun split (a :: b :: r) = let val (p, q) = split r in (a :: p, b :: q) end
        | split r = (r, [])
    in case xs of [] => [] | [x] => [x]
                | _ => let val (a, b) = split xs in merge (mergeSort cmp a, mergeSort cmp b) end end

  (* Order by finish, then start. The second key matters for a zero-length
     interval [f, f): it is compatible with one that finishes at f, but only an
     order that puts it after that one lets the scans below see so. *)
  fun byFinish ((s1, f1), (s2, f2)) =
    case Int.compare (f1, f2) of
        EQUAL => Int.compare (s1, s2)
      | order => order

  fun weightedIntervalSchedule (intervals : { start : int, finish : int, weight : int } list) =
    let
      val sorted = mergeSort
                     (fn (x : { start : int, finish : int, weight : int }, y) =>
                        byFinish ((#start x, #finish x), (#start y, #finish y)))
                     intervals
      val a = Vector.fromList sorted
      val n = Vector.length a
    in
      if n = 0 then 0
      else
        let
          val dp = Array.array (n, 0)
          fun opt i = if i < 0 then 0 else Array.sub (dp, i)
          (* latest j < i compatible with i: finish_j <= start_i *)
          fun lastCompat (i, j) =
            if j < 0 then ~1
            else if #finish (Vector.sub (a, j)) <= #start (Vector.sub (a, i)) then j
            else lastCompat (i, j - 1)
          fun fill i =
            if i >= n then ()
            else
              let
                val w = #weight (Vector.sub (a, i))
                val incl = w + opt (lastCompat (i, i - 1))
                val excl = opt (i - 1)
              in Array.update (dp, i, Int.max (incl, excl)); fill (i + 1) end
          val () = fill 0
        in Array.sub (dp, n - 1) end
    end

  fun maxNonOverlapping intervals =
    let
      val sorted = mergeSort byFinish intervals
      fun go ([], _, c) = c
        | go ((s, f) :: rest, lastFinish, c) =
            if s >= lastFinish then go (rest, f, c + 1)
            else go (rest, lastFinish, c)
    in go (sorted, valOf Int.minInt, 0) end
end
