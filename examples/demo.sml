(* demo.sml - a walkthrough of the dynamic-programming toolkit: 0/1 knapsack,
   longest increasing subsequence, coin change, matrix-chain multiplication,
   and weighted interval scheduling. Deterministic: identical output on every
   run and both compilers. *)

structure D = Dp

fun ints xs = "[" ^ String.concatWith "," (List.map Int.toString xs) ^ "]"
fun showOpt NONE = "impossible"
  | showOpt (SOME n) = Int.toString n

val () = print "0/1 knapsack (capacity 50, items (w,v) = [(10,60),(20,100),(30,120)]):\n"
val k = D.knapsackItems { capacity = 50, items = [(10,60),(20,100),(30,120)] }
val () = print ("  best value   = " ^ Int.toString (#value k) ^ "\n")
val () = print ("  chosen items = " ^ ints (#chosen k) ^ "\n")

val () = print "\nLongest increasing subsequence of [10,9,2,5,3,7,101,18]:\n"
val () = print ("  length = " ^ Int.toString (D.lis [10,9,2,5,3,7,101,18]) ^ "\n")
val () = print ("  one LIS = " ^ ints (D.lisSeq [10,9,2,5,3,7,101,18]) ^ "\n")

val () = print "\nCoin change with denominations [1,2,5]:\n"
val () = print ("  fewest coins for 11 = " ^ showOpt (D.coinChangeMin [1,2,5] 11) ^ "\n")
val () = print ("  ways to make 5      = " ^ Int.toString (D.coinChangeCount [1,2,5] 5) ^ "\n")

val () = print "\nMatrix-chain multiplication of dims [40,20,30,10,30]:\n"
val () = print ("  min scalar multiplications = " ^ Int.toString (D.matrixChain [40,20,30,10,30]) ^ "\n")

val () = print "\nWeighted interval scheduling:\n"
val wis = [ {start=1,finish=3,weight=5}, {start=2,finish=5,weight=6},
            {start=4,finish=6,weight=5}, {start=6,finish=7,weight=4} ]
val () = print ("  max total weight = " ^ Int.toString (D.weightedIntervalSchedule wis) ^ "\n")
