--  2026 Advent of Code in Ada, day 9: peaceful parlor
--  the line between perserverance and madness is very fine,
--  and i have crossed it so many times, and grown so familiar
--  with the territory on both sides, that i no longer recognize the line
--
--  but let's make one thing clear: this parlor was not peaceful
--  while i was trying to solve this puzzle!

pragma Ada_2022;

with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Text_IO;

with Mainboards_And_Locations; use Mainboards_And_Locations;
with Tiles_And_Channels;       use Tiles_And_Channels;

procedure Day09 is

   package IO renames Ada.Text_IO;
   use all type Ada.Containers.Count_Type;

   --  ----------------------------------------------------------------------
   --  SECTION constants
   --  ----------------------------------------------------------------------

   Puzzle : constant Puzzle_Mainboard := Read_Input ("input.txt");

   First_Price_Example : constant Mainboard (1 .. 3, 1 .. 3) :=
     [[Below_Right, Horizontal, Below_Left],
      [Vertical, Obstruction, Vertical],
      [Above_Right, Horizontal, Above_Left]];

   --  ----------------------------------------------------------------------
   --  SECTION Part 1
   --  ----------------------------------------------------------------------

   function Neighbor_To
     (Dir : Direction; Board : Mainboard; Row, Col : Positive) return Tile
   is
      Diff  : constant Offset := Dir_Offset (Dir);
      N_Row : constant Natural := Row + Diff.DRow;
      N_Col : constant Natural := Col + Diff.DCol;
   begin
      return Board (N_Row, N_Col);
   end Neighbor_To;
   --  the neighboring tile in the given direction
   --  from the indicated row and column

   function Neighbor_Conflicts_With
     (Board     : Mainboard;
      Row, Col  : Positive;
      Dir       : Direction;
      Candidate : Desirable_Tile) return Boolean
   is
      --  Channel information
      C_Channel : constant Channel := Tile_Channels (Candidate);
      C_Dir_1   : constant Direction := C_Channel (1);
      C_Dir_2   : constant Direction := C_Channel (2);
      C_Row_1   : constant Natural := Row + Dir_Offset (C_Dir_1).DRow;
      C_Col_1   : constant Natural := Col + Dir_Offset (C_Dir_1).DCol;
      C_Row_2   : constant Natural := Row + Dir_Offset (C_Dir_2).DRow;
      C_Col_2   : constant Natural := Col + Dir_Offset (C_Dir_2).DCol;
      --  Neighbor_To information
      N_Offset  : constant Offset := Dir_Offset (Dir);
      N_Row     : constant Natural := Row + N_Offset.DRow;
      N_Col     : constant Natural := Col + N_Offset.DCol;
   begin
      if not Is_On_Board (Board, N_Row, N_Col) then
         --  if the "neighbor" is off the board, then there's no conflict
         return False;
      end if;
      if Board (N_Row, N_Col) in Desirable_Tile then
         declare
            Neighbor  : constant Tile := Board (N_Row, N_Col);
            N_Channel : constant Channel := Tile_Channels (Neighbor);
            N_Dir_1   : constant Direction := N_Channel (1);
            N_Dir_2   : constant Direction := N_Channel (2);
            N_Row_1   : constant Positive := N_Row + Dir_Offset (N_Dir_1).DRow;
            N_Col_1   : constant Positive := N_Col + Dir_Offset (N_Dir_1).DCol;
            N_Row_2   : constant Positive := N_Row + Dir_Offset (N_Dir_2).DRow;
            N_Col_2   : constant Positive := N_Col + Dir_Offset (N_Dir_2).DCol;
         begin
            --  if Neighbor_To's channel would take us to the Candidate,
            --  and neither of its directions is the opposite
            --  of either of the Candidate's directions,
            --  then this conflicts
            if (N_Row_1 = Row
                and then N_Col_1 = Col
                and then N_Dir_1 /= Opposite (C_Dir_1)
                and then N_Dir_1 /= Opposite (C_Dir_2))
              or else
                (N_Row_2 = Row
                 and then N_Col_2 = Col
                 and then N_Dir_2 /= Opposite (C_Dir_1)
                 and then N_Dir_2 /= Opposite (C_Dir_2))
              or else
                (C_Row_1 = N_Row
                 and then C_Col_1 = N_Col
                 and then C_Dir_1 /= Opposite (N_Dir_1)
                 and then C_Dir_1 /= Opposite (N_Dir_2))
              or else
                (C_Row_2 = N_Row
                 and then C_Col_2 = N_Col
                 and then C_Dir_2 /= Opposite (N_Dir_1)
                 and then C_Dir_2 /= Opposite (N_Dir_2))
            then
               return True;
            end if;
         end;
      end if;
      return False;
   end Neighbor_Conflicts_With;
   --  True if placing Candidate on Board at position Row, Col
   --  would create a conflict with the neighbor in direction Dir

   procedure Try_To_Fix_Tile
     (Board : in out Mainboard; Row, Col : Positive; Changed : in out Boolean)
   is
      Num_Valid_Candidates : Natural := 0;
      Last_Valid_Candidate : Tile := Obstruction;
   begin
      for Candidate in Desirable_Tile loop
         declare
            Cand_Channel : constant Channel := Tile_Channels (Candidate);
            Dir_1        : constant Direction := Cand_Channel (1);
            Dir_2        : constant Direction := Cand_Channel (2);
            Row_1        : constant Natural := Row + Dir_Offset (Dir_1).DRow;
            Col_1        : constant Natural := Col + Dir_Offset (Dir_1).DCol;
            Row_2        : constant Natural := Row + Dir_Offset (Dir_2).DRow;
            Col_2        : constant Natural := Col + Dir_Offset (Dir_2).DCol;
         begin
            --  make sure we're in range
            if not (Is_On_Board (Board, Row_1, Col_1)
                    and then Is_On_Board (Board, Row_2, Col_2))
            then
               goto Next_Candidate;
            end if;
            --  make sure channels are not obstructed
            if Position_Obstructed (Board, Row, Col, Dir_1)
              or else Position_Obstructed (Board, Row, Col, Dir_2)
            then
               goto Next_Candidate;
            end if;
            --  make sure neighbors' channels don't conflict
            for Dir in Direction loop
               if Neighbor_Conflicts_With (Board, Row, Col, Dir, Candidate)
               then
                  goto Next_Candidate;
               end if;
            end loop;
            --  if we reach this, then this is a valid Singleton
            Num_Valid_Candidates := @ + 1;
            Last_Valid_Candidate := Candidate;
         end;
         <<Next_Candidate>>
      end loop;
      if Num_Valid_Candidates = 1 then
         Board (Row, Col) := Last_Valid_Candidate;
         Changed := True;
      end if;
   end Try_To_Fix_Tile;
   --  tries to assign a tile to row Row and column Col of Board.
   --  if it finds only one solution, then it assigns the tile; otherwise,
   --  the tile is left unchanged
   --  it does not check first that the tile is damaged!

   function Filled_By_Immediate_Compulsion (Board : Mainboard) return Mainboard
   is
      Result         : Mainboard (Board'Range (1), Board'Range (2)) := Board;
      Still_Changing : Boolean := True;
   begin
      while Still_Changing loop
         Still_Changing := False;
         for Row in Result'Range (1) loop
            for Col in Result'Range (2) when Result (Row, Col) = Damaged loop
               Try_To_Fix_Tile (Result, Row, Col, Still_Changing);
            end loop;
         end loop;
      end loop;
      return Result;
   end Filled_By_Immediate_Compulsion;
   --  returns a copy of Board, with all damaged tiles
   --  whose values are immediately inferred from a neighbor
   --  replaced by those values

   --  ----------------------------------------------------------------------
   --  SECTION Part 2
   --  ----------------------------------------------------------------------

   --  ----------------------------------------------------------------------
   --  SUBSECTION utility functions
   --  ----------------------------------------------------------------------

   function Damaged_Subboard
     (Board : Mainboard; Row, Col : Positive) return Mainboard
   is
      To_Do             : Location_Queue;
      Visited           : Location_Set;
      Max_Row, Max_Col  : Positive := Positive'First;
      Min_Row, Min_Col  : Positive := Positive'Last;
      Subboard_Expanded : Boolean := True;
   begin
      if Board (Row, Col) /= Damaged then
         raise Invalid_Start;
      end if;
      --  BFS our way into the connected damaged region at Row, Col
      To_Do.Enqueue ((Row, Col));
      Visited.Insert ((Row, Col));
      while Natural (To_Do.Current_Use) > 0 loop
         declare
            Current : Location;
         begin
            To_Do.Dequeue (Current);
            Min_Row := Positive'Min (@, Current.Row);
            Max_Row := Positive'Max (@, Current.Row);
            Min_Col := Positive'Min (@, Current.Col);
            Max_Col := Positive'Max (@, Current.Col);
            for Dir in Direction loop
               declare
                  Next_Row : constant Natural :=
                    Current.Row + Dir_Offset (Dir).DRow;
                  Next_Col : constant Natural :=
                    Current.Col + Dir_Offset (Dir).DCol;
               begin
                  if Is_On_Board (Board, Next_Row, Next_Col)
                    and then Board (Next_Row, Next_Col) = Damaged
                  then
                     declare
                        Next_Loc : constant Location := (Next_Row, Next_Col);
                     begin
                        if not Visited.Contains (Next_Loc) then
                           To_Do.Enqueue (Next_Loc);
                           Visited.Insert (Next_Loc);
                        end if;
                     end;
                  end if;
               end;
            end loop;
         end;
      end loop;
      --  expand the subboard so that the only damaged parts on the edge are
      --  those on the board's border; necessary for algorithim's correctness
      while Subboard_Expanded loop
         Subboard_Expanded := False;
         while Min_Row > Board'First (1)
           and then
             (for some Col in Min_Col .. Max_Col =>
                Board (Min_Row, Col) = Damaged)
         loop
            Min_Row := @ - 1;
            Subboard_Expanded := True;
         end loop;
         while Min_Col > Board'First (2)
           and then
             (for some Row in Min_Row .. Max_Row =>
                Board (Row, Min_Col) = Damaged)
         loop
            Min_Col := @ - 1;
            Subboard_Expanded := True;
         end loop;
         while Max_Row < Board'Last (1)
           and then
             (for some Col in Min_Col .. Max_Col =>
                Board (Max_Row, Col) = Damaged)
         loop
            Max_Row := @ + 1;
            Subboard_Expanded := True;
         end loop;
         while Max_Col < Board'Last (2)
           and then
             (for some Row in Min_Row .. Max_Row =>
                Board (Row, Max_Col) = Damaged)
         loop
            Max_Col := @ + 1;
            Subboard_Expanded := True;
         end loop;
      end loop;
      --  copy and return
      declare
         Result : Mainboard (Min_Row .. Max_Row, Min_Col .. Max_Col);
      begin
         for Row in Min_Row .. Max_Row loop
            for Col in Min_Col .. Max_Col loop
               Result (Row, Col) := Board (Row, Col);
            end loop;
         end loop;
         return Result;
      end;
   end Damaged_Subboard;
   --  find the smallest subboard of Board containing row Row and column Col
   --  whose borders either lack damaged columns or are a border of Board.
   --  the algorithm assumes Board must be damaged at indicated row and column

   function Crossed_While_Tracing
     (Board                : Mainboard;
      Start_Row, Start_Col : Positive;
      Start_Dir            : Direction) return Boolean
   is
      Already_Visited : array (Board'Range (1), Board'Range (2)) of Boolean :=
        [others => [others => False]];
      Row             : Natural := Start_Row;
      Col             : Natural := Start_Col;
      Dir             : Direction := Start_Dir;
      Self_Crossing   : Boolean := False;
   begin
      while Is_On_Board (Board, Row, Col)
        and then Board (Row, Col) in Desirable_Tile
      loop
         if Already_Visited (Row, Col) then
            Self_Crossing := True;
            exit;
         end if;
         Already_Visited (Row, Col) := True;
         if Tile_Channels (Board (Row, Col)) (1) = Opposite (Dir) then
            Dir := Tile_Channels (Board (Row, Col)) (2);
         else
            Dir := Tile_Channels (Board (Row, Col)) (1);
         end if;
         Row := @ + Dir_Offset (Dir).DRow;
         Col := @ + Dir_Offset (Dir).DCol;
      end loop;
      return Self_Crossing;
   end Crossed_While_Tracing;
   --  True iff starting a State on Board at position Start_Row, Start_Col
   --  in direction Dir would lead to a self-crossing

   function Has_Cycle
     (Board : Mainboard; Min_Row, Max_Row, Min_Col, Max_Col : Positive)
      return Boolean is
   begin
      for Row in Min_Row .. Max_Row loop
         for Col in Min_Col .. Max_Col loop
            if Board (Row, Col) in Desirable_Tile then
               for Dir of Tile_Channels (Board (Row, Col)) loop
                  if Crossed_While_Tracing (Board, Row, Col, Dir) then
                     return True;
                  end if;
               end loop;
            end if;
         end loop;
      end loop;
      return False;
   end Has_Cycle;
   --  True iff starting a State on the indicated subregion of Board
   --  would lead to a cycle; i.e., at some point,
   --  will the State would come back on itself

   function Has_Cycle (Board : Mainboard) return Boolean
   is (Has_Cycle
         (Board,
          Board'First (1),
          Board'Last (1),
          Board'First (2),
          Board'Last (2)));
   --  True iff starting a State somewhere on Board would lead to a cycle;
   --  i.e., at some point, will the State would come back on itself

   function Only_One_Cycle (Board : Mainboard) return Boolean is
      Already_Visited : array (Board'Range (1), Board'Range (2)) of Boolean :=
        [others => [others => False]];
      Row             : Natural := 1;
      Col             : Natural := 1;
      Dir             : Direction := Tile_Channels (Board (1, 1)) (1);
      Number_To_Hit   : Natural := 0;
      Visited         : Natural := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            if Board (Row, Col) in Desirable_Tile then
               Number_To_Hit := @ + 1;
            end if;
         end loop;
      end loop;
      while Is_On_Board (Board, Row, Col)
        and then Board (Row, Col) in Desirable_Tile
        and then Visited < Number_To_Hit
      loop
         Visited := @ + 1;
         if Already_Visited (Row, Col)
           and then (Row /= 1 or else Col /= 1)
           and then Visited < Number_To_Hit
         then
            return False;
         end if;
         Already_Visited (Row, Col) := True;
         if Tile_Channels (Board (Row, Col)) (1) = Opposite (Dir) then
            Dir := Tile_Channels (Board (Row, Col)) (2);
         else
            Dir := Tile_Channels (Board (Row, Col)) (1);
         end if;
         Row := @ + Dir_Offset (Dir).DRow;
         Col := @ + Dir_Offset (Dir).DCol;
      end loop;
      return True;
   end Only_One_Cycle;
   --  True iff Board has a cycle, but only one, AND this one cycle
   --  covers all desirable tils on the board

   --  ----------------------------------------------------------------------
   --  SUBSECTION Breadth-First Searches
   --  ----------------------------------------------------------------------

   type Explorer (Min_Row, Max_Row, Min_Col, Max_Col : Positive) is record
      Num_Damaged : Natural;
      Position    : Location;
      Board       : Mainboard (Min_Row .. Max_Row, Min_Col .. Max_Col);
   end record;
   --  state of a breadth-first search for completions of Board
   --  @field Num_Damaged number of damaged tiles remaining
   --         (this should equql Count_Damaged_Tiles (Board))
   --  @field Position exploration will occur here on the next round

   function Merge (Board, Replacement : Mainboard) return Mainboard is
      Result : Mainboard := Board;
   begin
      for Row in Replacement'Range (1) loop
         for Col in Replacement'Range (2) loop
            Result (Row, Col) := Replacement (Row, Col);
         end loop;
      end loop;
      return Result;
   end Merge;
   --  merges Replacement into Board; Replacement can be of smaller dimension;
   --  only corresponding indices are overwritten

   function Channels_Conflict_With_State
     (Candidate : Tile; State : Explorer) return Boolean
   is (for some Dir in Direction =>
         Is_On_Board (State.Board, State.Position.Row, State.Position.Col, Dir)
         and then
           Neighbor_Conflicts_With
             (State.Board,
              State.Position.Row,
              State.Position.Col,
              Dir,
              Candidate));

   function Channels_Obstructed
     (Candidate : Tile; Board : Mainboard; State : Explorer) return Boolean
   is (for some Dir of Tile_Channels (Candidate) =>
         Position_Obstructed
           (Board, State.Position.Row, State.Position.Col, Dir));

   function Local_Fill
     (Board : Mainboard; Row, Col : Positive) return Mainboard_Set
   is
      Result : Mainboard_Set;

      Damaged_Area : constant Mainboard := Damaged_Subboard (Board, Row, Col);
      Num_Damaged  : constant Natural := Count_All_Damage (Damaged_Area);
      Min_Row      : constant Positive := Damaged_Area'First (1);
      Max_Row      : constant Positive := Damaged_Area'Last (1);
      Min_Col      : constant Positive := Damaged_Area'First (2);
      Max_Col      : constant Positive := Damaged_Area'Last (2);

      subtype This_Explorer is Explorer (Min_Row, Max_Row, Min_Col, Max_Col);

      Current : This_Explorer;

      package Explorer_Queue_Interfaces is new
        Ada.Containers.Synchronized_Queue_Interfaces
          (Element_Type => This_Explorer);
      package Explorer_Queues is new
        Ada.Containers.Unbounded_Synchronized_Queues
          (Queue_Interfaces => Explorer_Queue_Interfaces);
      subtype Explorer_Queue is Explorer_Queues.Queue;

      package Board_Sets is new
        Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Mainboard);
      subtype Board_Set is Board_Sets.Set;

      To_Do   : Explorer_Queue;
      Visited : Board_Set;

   begin

      if Num_Damaged = 0
        or else
          (for all Dir in Direction =>
             Is_On_Board (Board, Row, Col, Dir)
             and then
               ((Neighbor_To (Dir, Board, Row, Col) = Damaged)
                or else Neighbor_To (Dir, Board, Row, Col) = Obstruction))
      then
         raise Invalid_Start with Row'Image & Col'Image;
      end if;
      To_Do.Enqueue
        ((Min_Row,
          Max_Row,
          Min_Col,
          Max_Col,
          Count_All_Damage (Damaged_Area),
          (Row, Col),
          Damaged_Area));
      while Natural (To_Do.Current_Use) > 0 loop
         To_Do.Dequeue (Current);
         if Visited.Contains (Current.Board) then
            goto Next_Explorer;
         end if;
         Visited.Insert (Current.Board);
         if Current.Num_Damaged = 0 then
            declare
               Test_Board : constant Mainboard := Merge (Board, Current.Board);
            begin
               if Only_One_Cycle (Test_Board) then
                  Result.Insert (Current.Board);
               end if;
            end;
            goto Next_Explorer;
         end if;
         --  find a candidate for the desired location
         for Candidate in Desirable_Tile loop
            --  discard candidates whose channels conflict with State state
            if Channels_Conflict_With_State (Candidate, Current) then
               goto Next_Candidate;
            end if;
            --  discard candidates whose channels might be obstructed
            if Channels_Obstructed (Candidate, Board, Current) then
               goto Next_Candidate;
            end if;
            --  candidate is clear... mostly... try to queue it
            declare
               Next : This_Explorer := Current;
            begin
               Next.Board (Current.Position.Row, Current.Position.Col) :=
                 Candidate;
               --  these checks for different board bounds are
               --  to enable this algorithm to work on the examples
               --  some of whose damaged area we cannot narrow
               --  from the entire board -- checking for a cycle will keep us
               --  from recognizing the solution
               if Board_Bounds_Differ (Damaged_Area, Board)
                 and then Has_Cycle (Next.Board)
               then
                  goto Next_Candidate;
               end if;
               Next.Num_Damaged := @ - 1;
               if Next.Num_Damaged = 0 then
                  if Board_Bounds_Differ (Damaged_Area, Board) then
                     if not Has_Cycle (Next.Board) then
                        To_Do.Enqueue (Next);
                     end if;
                  else
                     if Only_One_Cycle (Next.Board) then
                        To_Do.Enqueue (Next);
                     end if;
                  end if;
               end if;
               --  enqueue all possible next states from this one
               for Next_Row in Next.Board'Range (1) loop
                  for Next_Col in Next.Board'Range (2) loop
                     if Next.Board (Next_Row, Next_Col) = Damaged then
                        Next.Position.Row := Next_Row;
                        Next.Position.Col := Next_Col;
                        To_Do.Enqueue (Next);
                     end if;
                  end loop;
               end loop;
            end;
            <<Next_Candidate>>
         end loop;
         <<Next_Explorer>>
      end loop;
      return Result;
   end Local_Fill;
   --  finds and returns solutions to filling a damaged section of Board
   --  starting at row Row, column Col, such that none of the solutions
   --  have a cycle

   Failed_To_Merge_Solutions : exception;
   --  never raised, fortunately, but would be raised when all attempts
   --  to merge an incomplete global solution with a complete local solution
   --  yields only solutions with multiple cycles

   function Merged_Solution
     (Board : Mainboard; Candidates : in out Location_To_Replacements_Map)
      return Mainboard
   is
      use Location_To_Replacements_Maps;
      Possibilities, Next_Possibilities : Mainboard_Set;
      Next_Cursor                       : Cursor := Candidates.First;
      Last_Position                     : Location := Key (Next_Cursor);
      Current_Position                  : Location;
      Replacements                      : Mainboard_Set :=
        Element (Next_Cursor);
   begin
      --  this algorithm goes through the candidates
      --  prime
      Candidates.Delete (Next_Cursor);
      for Replacement of Replacements loop
         declare
            Possible_Merge : constant Mainboard := Merge (Board, Replacement);
         begin
            Possibilities.Insert (Possible_Merge);
         end;
      end loop;

      --  expand the solved board
      while not Candidates.Is_Empty loop
         IO.Put_Line ("Candidates:" & Candidates.Length'Image);
         IO.Put_Line ("Possibilities:" & Possibilities.Length'Image);
         Current_Position := Candidates.First_Key;
         --  extract closest candidate
         Last_Position := Current_Position;
         Replacements := Candidates.Element (Last_Position);
         Candidates.Delete (Last_Position);
         IO.Put_Line
           ("Choosing"
            & Current_Position.Row'Image
            & Current_Position.Col'Image
            & " which has"
            & Replacements.Length'Image
            & " replacements");
         Next_Possibilities.Clear;
         for Replacement of Replacements loop
            for Possibility of Possibilities loop
               declare
                  New_Possibility : constant Mainboard :=
                    Merge (Possibility, Replacement);
               begin
                  if Candidates.Is_Empty then
                     if Only_One_Cycle (New_Possibility) then
                        Next_Possibilities.Include (New_Possibility);
                     end if;
                  elsif not Has_Cycle
                              (New_Possibility,
                               Replacement'First (1),
                               Replacement'Last (1),
                               Replacement'First (2),
                               Replacement'Last (2))
                  then
                     Next_Possibilities.Include (New_Possibility);
                  end if;
               end;
            end loop;
         end loop;
         Possibilities := Next_Possibilities;
      end loop;
      IO.Put_Line
        ("Finished with" & Possibilities.Length'Image & " possibilities");
      for Possibility of Possibilities loop
         if Only_One_Cycle (Possibility) then
            return Possibility;
         end if;
      end loop;
      raise Failed_To_Merge_Solutions;
   end Merged_Solution;
   --  attempts to merge Board, an incomplete global solution,
   --  with Candidates, a map of damaged locations
   --  to complete local solutions
   --  @exception Failed_To_Merge_Solutions when every merge leads to a cycle

   function Global_Fill (Board : Mainboard) return Mainboard is
      Candidates      : Location_To_Replacements_Map;
      Already_Checked : Location_Set;
   begin
      --  the algorithm is divide and conquer, with two major steps
      --  1. for each damaged section of the board, find appropriate solutions
      --     that do not introduce a local cycle -- BFS is used for this
      --  2. merge these solutions until only one remains
      for Row in Board'Range (1) loop
         for Col in
           Board'Range (2)
           when not Already_Checked.Contains ((Row, Col))
         loop
            if Board (Row, Col) = Damaged then
               declare
                  Local_Solutions : constant Mainboard_Set :=
                    Local_Fill (Board, Row, Col);
               begin
                  if Local_Solutions.Is_Empty then
                     raise Failed_To_Merge_Solutions;
                  end if;
                  for M_Row in Local_Solutions.First_Element'Range (1) loop
                     for M_Col in Local_Solutions.First_Element'Range (2) loop
                        Already_Checked.Include ((M_Row, M_Col));
                     end loop;
                  end loop;
                  Candidates.Insert ((Row, Col), Local_Solutions);
                  if Natural (Local_Solutions.Length) > 1 then
                     IO.Put_Line ("Added" & Local_Solutions.Length'Image);
                  end if;
               end;
            end if;
         end loop;
      end loop;
      IO.Put_Line
        ("Descending into a chain of"
         & Candidates.Length'Image
         & " possibilities");
      for Cursor in Candidates.Iterate loop
         IO.Put (Location_To_Replacements_Maps.Key (Cursor)'Image);
      end loop;
      IO.New_Line;
      return Merged_Solution (Board, Candidates);
   end Global_Fill;
   --  fills Board, which should have been preprocessed by
   --  Filled_By_Immediate_Compulsion, as long as this can be done

   --  ----------------------------------------------------------------------
   --  SECTION solution
   --  ----------------------------------------------------------------------

begin

   --  ----------------------------------------------------------------------
   --  SUBSECTION testing examples given in the puzzle
   --  ----------------------------------------------------------------------

   IO.Put_Line (Price (Above_Left, 25, 2)'Image & " = 26338");
   IO.Put_Line (Price (First_Price_Example)'Image & " = 50104");

   Put_Board (Medium_Example);
   IO.New_Line;
   declare
      Filled_Board            : constant Mainboard :=
        Filled_By_Immediate_Compulsion (Medium_Example);
      Completely_Filled_Board : constant Mainboard :=
        Global_Fill (Filled_Board);
   begin
      Put_Board (Filled_Board);
      IO.Put_Line ("This costs" & Price (Filled_Board)'Image);
      Put_Board (Completely_Filled_Board);
      IO.Put_Line ("This costs" & Price (Completely_Filled_Board)'Image);
      IO.Put_Line
        ("Has only one cycle? "
         & Only_One_Cycle (Completely_Filled_Board)'Image);
   end;

   Put_Board (Larger_Example);
   IO.New_Line;
   declare
      Filled_Board            : constant Mainboard :=
        Filled_By_Immediate_Compulsion (Larger_Example);
      Completely_Filled_Board : constant Mainboard :=
        Global_Fill (Filled_Board);
   begin
      Put_Board (Filled_Board);
      IO.Put_Line ("This costs" & Price (Filled_Board)'Image);
      Put_Board (Completely_Filled_Board);
      IO.Put_Line ("This costs" & Price (Completely_Filled_Board)'Image);
      IO.Put_Line
        ("Has only one cycle? "
         & Only_One_Cycle (Completely_Filled_Board)'Image);
   end;

   declare
      Test_Solution : constant Mainboard := Read_Input ("test.txt");
      --  i needed this while debugging; IIRC it's a partial solution
      --  to something in the main problem, but it might come from
      --  an example
   begin
      IO.Put_Line
        ("Test solution has cycle? "
         & Boolean'Image (Only_One_Cycle (Test_Solution)));
   end;

   --  ----------------------------------------------------------------------
   --  SUBSECTION the actual puzzle
   --  ----------------------------------------------------------------------

   declare
      Filled_Board            : constant Mainboard :=
        Filled_By_Immediate_Compulsion (Puzzle);
      Num_Damaged             : constant Natural :=
        Count_All_Damage (Filled_Board);
      Completely_Filled_Board : constant Mainboard :=
        Global_Fill (Filled_Board);
   begin
      IO.Put_Line ("Puzzle would cost" & Price (Filled_Board)'Image);
      IO.Put_Line ("There are" & Num_Damaged'Image & " damaged tiles");
      IO.Put_Line
        ("Around (4,2) there are"
         & Count_Local_Damage (Filled_Board, 4, 2)'Image
         & " damaged tiles");
      IO.Put_Line (Only_One_Cycle (Completely_Filled_Board)'Image);
      IO.Put_Line
        ("It would take"
         & Price (Completely_Filled_Board)'Image
         & " to print the entire Replacements");
   end;

end Day09;
