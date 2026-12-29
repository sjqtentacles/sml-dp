(* Tests for sml-dp: 0/1 knapsack, longest increasing subsequence, coin change
   (min coins / number of ways), matrix-chain multiplication, and (weighted)
   interval scheduling. Reference values are the canonical textbook examples,
   computed by hand. *)

structure Tests =
struct
  open Harness
  structure D = Dp

  fun showOpt NONE = "NONE"
    | showOpt (SOME n) = "SOME " ^ Int.toString n
  fun checkOpt name (e, a) =
    if e = a then check name true
    else check (name ^ ": " ^ showOpt e ^ " <> " ^ showOpt a) false

  (* is `sub` a subsequence of `xs`? *)
  fun isSubseq (sub, xs) =
    let
      fun go ([], _) = true
        | go (_ :: _, []) = false
        | go (s :: ss, y :: ys) = if s = y then go (ss, ys) else go (s :: ss, ys)
    in go (sub, xs) end
  fun strictlyIncreasing [] = true
    | strictlyIncreasing [_] = true
    | strictlyIncreasing (x :: y :: rest) = x < y andalso strictlyIncreasing (y :: rest)

  fun checkIntInf name (e, a) =
    if e = a then check name true
    else check (name ^ ": " ^ IntInf.toString e ^ " <> " ^ IntInf.toString a) false
  fun raisesInvalid f = (ignore (f ()); false) handle D.Invalid _ => true | _ => false

  (* `int` result, or whether it overflowed: the outcome depends on the width of
     the default int, so compare against what the exact value allows. *)
  fun fitsOrOverflows (f, exact : IntInf.int) =
    let
      val fits = case Int.maxInt of
                     NONE => true
                   | SOME m => exact <= IntInf.fromInt m
    in (IntInf.fromInt (f ()) = exact andalso fits)
       handle Overflow => not fits
    end

  fun runAll () =
    let
      val () = section "knapsack: reference vector"
      val ks = { capacity = 50, items = [(10,60),(20,100),(30,120)] }
      val () = checkInt "knapsack cap50 = 220" (220, D.knapsack ks)
      val ksI = D.knapsackItems ks
      val () = checkInt "knapsackItems value" (220, #value ksI)
      val () = checkIntList "knapsackItems chosen" ([1,2], #chosen ksI)

      val () = section "knapsack: edge cases + consistency"
      val () = checkInt "no items" (0, D.knapsack { capacity = 10, items = [] })
      val () = checkInt "zero capacity" (0, D.knapsack { capacity = 0, items = [(1,5)] })
      val () = checkInt "negative capacity -> 0" (0, D.knapsack { capacity = ~5, items = [(1,5)] })
      val () = checkInt "all items fit"
                 (15, D.knapsack { capacity = 100, items = [(10,5),(20,4),(30,6)] })
      val () = checkInt "item too heavy" (0, D.knapsack { capacity = 5, items = [(10,99)] })
      val () = checkInt "pick best single"
                 (60, D.knapsack { capacity = 10, items = [(10,60),(10,50)] })
      val bigK = { capacity = 10, items = [(2,3),(3,4),(4,5),(5,6)] }
      val bigI = D.knapsackItems bigK
      val () = check "chosen weights within capacity"
                 (List.foldl (fn (i, s) => s + #1 (List.nth (#items bigK, i))) 0 (#chosen bigI)
                  <= #capacity bigK)
      val () = check "chosen values sum to reported value"
                 (List.foldl (fn (i, s) => s + #2 (List.nth (#items bigK, i))) 0 (#chosen bigI)
                  = #value bigI)

      val () = check "negative weight -> Invalid"
                 (raisesInvalid (fn () => D.knapsack { capacity = 5, items = [(~1,10)] }))
      val () = check "negative weight, items form -> Invalid"
                 (raisesInvalid (fn () =>
                    D.knapsackItems { capacity = 5, items = [(1,1),(~3,0)] }))
      val () = checkInt "zero weight is allowed"
                 (12, D.knapsack { capacity = 5, items = [(0,2),(5,10)] })

      val () = section "lis: reference vector"
      val () = checkInt "lis classic = 4" (4, D.lis [10,9,2,5,3,7,101,18])
      val () = checkIntList "lisSeq classic" ([2,5,7,101], D.lisSeq [10,9,2,5,3,7,101,18])

      val () = section "lis: edge cases + properties"
      val () = checkInt "empty lis" (0, D.lis [])
      val () = checkIntList "empty lisSeq" ([], D.lisSeq [])
      val () = checkInt "single" (1, D.lis [42])
      val () = checkInt "strictly increasing" (5, D.lis [1,2,3,4,5])
      val () = checkInt "strictly decreasing" (1, D.lis [5,4,3,2,1])
      val () = checkInt "all equal (strict)" (1, D.lis [7,7,7,7])
      val () = checkIntList "decreasing seq -> earliest" ([5], D.lisSeq [5,4,3,2,1])
      val lisInputs = [[10,9,2,5,3,7,101,18],[3,1,8,2,5],[1,2,3],[9],[],[4,4,4,5,1,2]]
      val () =
        List.app
          (fn xs =>
             let val s = D.lisSeq xs
             in
               check "lisSeq is subsequence" (isSubseq (s, xs));
               check "lisSeq strictly increasing" (strictlyIncreasing s);
               checkInt "lisSeq length = lis" (D.lis xs, List.length s)
             end)
          lisInputs

      val () = section "coinChangeMin: reference + edges"
      val () = checkOpt "min [1,2,5] 11 = 3" (SOME 3, D.coinChangeMin [1,2,5] 11)
      val () = checkOpt "min [1,2,5] 0 = 0" (SOME 0, D.coinChangeMin [1,2,5] 0)
      val () = checkOpt "min [2] 3 = NONE" (NONE, D.coinChangeMin [2] 3)
      val () = checkOpt "min [2] 4 = 2" (SOME 2, D.coinChangeMin [2] 4)
      val () = checkOpt "min [] 5 = NONE" (NONE, D.coinChangeMin [] 5)
      val () = checkOpt "min [1] 5 = 5" (SOME 5, D.coinChangeMin [1] 5)
      val () = checkOpt "min [3,7] 14 = 2" (SOME 2, D.coinChangeMin [3,7] 14)
      val () = checkOpt "min [3,7] 5 = NONE" (NONE, D.coinChangeMin [3,7] 5)
      val () = checkOpt "min [186,419,83,408] 6249" (SOME 20, D.coinChangeMin [186,419,83,408] 6249)

      val () = section "coinChangeCount: reference + edges"
      val () = checkInt "count [1,2,5] 5 = 4" (4, D.coinChangeCount [1,2,5] 5)
      val () = checkInt "count [1,2,5] 0 = 1" (1, D.coinChangeCount [1,2,5] 0)
      val () = checkInt "count [] 5 = 0" (0, D.coinChangeCount [] 5)
      val () = checkInt "count [2] 4 = 1" (1, D.coinChangeCount [2] 4)
      val () = checkInt "count [2] 3 = 0" (0, D.coinChangeCount [2] 3)
      val () = checkInt "count [1,2,3] 4 = 4" (4, D.coinChangeCount [1,2,3] 4)
      val () = checkInt "count [1,2,5] 11 = 11" (11, D.coinChangeCount [1,2,5] 11)

      val () = checkInt "count [1,1] 2 = 1 (repeat ignored)" (1, D.coinChangeCount [1,1] 2)
      val () = checkInt "count [5,1,2,5,1] 5 = 4" (4, D.coinChangeCount [5,1,2,5,1] 5)
      val () = checkInt "count skips non-positive coins" (4, D.coinChangeCount [0,1,~2,2,5] 5)
      val uk = [1,2,5,10,20,50,100,200]
      val () = checkInt "count UK coins 200 = 73682" (73682, D.coinChangeCount uk 200)
      val () = checkIntInf "countInf UK coins 200" (73682, D.coinChangeCountInf uk 200)
      val () = checkIntInf "countInf UK coins 2000" (23812353521, D.coinChangeCountInf uk 2000)
      val () = check "count above maxInt overflows, never wraps"
                 (fitsOrOverflows (fn () => D.coinChangeCount uk 2000, 23812353521))
      val () = checkIntInf "countInf negative amount = 0" (0, D.coinChangeCountInf [1] ~1)

      val () = section "matrixChain: reference + edges"
      val () = checkInt "chain [40,20,30,10,30] = 26000"
                 (26000, D.matrixChain [40,20,30,10,30])
      val () = checkInt "chain [10,20,30] = 6000" (6000, D.matrixChain [10,20,30])
      val () = checkInt "chain [10,30,5,60] = 4500" (4500, D.matrixChain [10,30,5,60])
      val () = checkInt "chain single matrix = 0" (0, D.matrixChain [10,20])
      val () = checkInt "chain one dim = 0" (0, D.matrixChain [5])
      val () = checkInt "chain empty = 0" (0, D.matrixChain [])

      val () = checkInt "chain with a costly split = 100001"
                 (100001, D.matrixChain [1,50000,1,50000,1])
      val () = checkInt "chain [30,35,15,5,10,20,25] = 15125"
                 (15125, D.matrixChain [30,35,15,5,10,20,25])
      val () = checkIntInf "chainInf [1291,1291,1291]"
                 (2151685171, D.matrixChainInf [1291,1291,1291])
      val () = check "chain above maxInt overflows, never wraps"
                 (fitsOrOverflows (fn () => D.matrixChain [1291,1291,1291], 2151685171))
      val () = checkIntInf "chainInf empty = 0" (0, D.matrixChainInf [])

      val () = section "weightedIntervalSchedule"
      val wis = [ {start=1,finish=3,weight=5}, {start=2,finish=5,weight=6},
                  {start=4,finish=6,weight=5}, {start=6,finish=7,weight=4} ]
      val () = checkInt "weighted = 14" (14, D.weightedIntervalSchedule wis)
      val () = checkInt "weighted empty = 0" (0, D.weightedIntervalSchedule [])
      val () = checkInt "weighted single"
                 (9, D.weightedIntervalSchedule [ {start=0,finish=1,weight=9} ])
      val wis2 = [ {start=1,finish=10,weight=5}, {start=2,finish=3,weight=6},
                   {start=4,finish=5,weight=7} ]
      val () = checkInt "weighted overlapping = 13" (13, D.weightedIntervalSchedule wis2)

      (* [5,5) and [3,5) are compatible, in either input order *)
      val z1 = {start=5,finish=5,weight=1} and z2 = {start=3,finish=5,weight=1}
      val () = checkInt "weighted zero-length first" (2, D.weightedIntervalSchedule [z1,z2])
      val () = checkInt "weighted zero-length last" (2, D.weightedIntervalSchedule [z2,z1])
      val () = checkInt "weighted zero-length twice" (3, D.weightedIntervalSchedule [z1,z2,z1])

      val () = section "maxNonOverlapping"
      val () = checkInt "chain of 3" (3, D.maxNonOverlapping [(1,2),(2,3),(3,4)])
      val () = checkInt "reference 4 intervals -> 3"
                 (3, D.maxNonOverlapping [(1,3),(2,5),(4,6),(6,7)])
      val () = checkInt "long blocks short" (2, D.maxNonOverlapping [(1,5),(2,3),(3,4)])
      val () = checkInt "empty = 0" (0, D.maxNonOverlapping [])
      val () = checkInt "all overlap = 1" (1, D.maxNonOverlapping [(1,10),(2,9),(3,8)])
      val () = checkInt "zero-length first" (2, D.maxNonOverlapping [(5,5),(3,5)])
      val () = checkInt "zero-length last" (2, D.maxNonOverlapping [(3,5),(5,5)])
      val () = checkInt "zero-length inside does not fit"
                 (1, D.maxNonOverlapping [(4,4),(3,5)])
    in
      Harness.run ()
    end

  val run = runAll
end
