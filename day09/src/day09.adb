pragma Ada_2022;

with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Text_IO;

procedure Day09 is

   package IO renames Ada.Text_IO;

   use all type Ada.Containers.Count_Type;

   type Tile is
     (Obstruction,
      Damaged,
      Above_Left,
      Above_Right,
      Below_Left,
      Below_Right,
      Horizontal,
      Vertical);

   subtype Desirable_Tile is Tile range Above_Left .. Vertical;

   type Mainboard is array (Positive range <>, Positive range <>) of Tile
   with Default_Component_Value => Obstruction;

   function "<" (Left, Right : Mainboard) return Boolean is
      Left_Dimension  : constant Positive := Left'Length (1) * Left'Length (2);
      Right_Dimension : constant Positive :=
        Right'Length (1) * Right'Length (2);
   begin
      if Left_Dimension < Right_Dimension then
         return True;
      elsif Left_Dimension > Right_Dimension then
         return False;
      end if;
      if Left'Length (1) < Right'Length (1) then
         return True;
      elsif Left'Length (1) > Right'Length (1) then
         return False;
      end if;
      --  rows and dimensions are equal, forcing columns to be equal
      for Row in Left'Range (1) loop
         for Col in Left'Range (2) loop
            if Left (Row, Col) < Right (Row, Col) then
               return True;
            elsif Left (Row, Col) > Right (Row, Col) then
               return False;
            end if;
         end loop;
      end loop;
      --  they must be equal
      return False;
   end "<";

   subtype Puzzle_Mainboard is Mainboard (1 .. 140, 1 .. 140);

   Invalid_Input : exception;

   function Read_Input (Filename : String) return Mainboard is
      Input : IO.File_Type;
   begin
      declare
         Rows, Cols : Natural := 0;
      begin
         IO.Open (Input, IO.In_File, Filename);
         while not IO.End_Of_File (Input) loop
            declare
               Line : constant String := IO.Get_Line (Input);
            begin
               Cols := Line'Length;
               Rows := @ + 1;
            end;
         end loop;
         IO.Close (Input);
         declare
            Result : Mainboard (1 .. Rows, 1 .. Cols);
         begin
            IO.Open (Input, IO.In_File, Filename);
            for Row in Result'Range (1) loop
               declare
                  Line : constant String := IO.Get_Line (Input);
               begin
                  for Col in Result'Range (2) loop
                     Result (Row, Col) :=
                       (case Line (Col) is
                          when 'J'    => Above_Left,
                          when 'L'    => Above_Right,
                          when '7'    => Below_Left,
                          when 'F'    => Below_Right,
                          when '.'    => Damaged,
                          when '-'    => Horizontal,
                          when '#'    => Obstruction,
                          when '|'    => Vertical,
                          when others =>
                            raise Invalid_Input with [1 => Line (Col)]);
                  end loop;
               end;
            end loop;
            IO.Close (Input);
            return Result;
         end;
      end;
   end Read_Input;

   Representation : constant array (Tile) of Character :=
     [Obstruction => '#',
      Damaged     => '.',
      Vertical    => '|',
      Horizontal  => '-',
      Below_Right => 'F',
      Below_Left  => '7',
      Above_Left  => 'J',
      Above_Right => 'L'];

   procedure Put_Board (Board : Mainboard) is
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            IO.Put (Representation (Board (Row, Col)));
         end loop;
         IO.New_Line;
      end loop;
   end Put_Board;

   procedure Put_Difference (Current, Goal : Mainboard) is
      All_Differences, Serious_Differences : Natural := 0;
   begin
      for Row in Current'Range (1) loop
         for Col in Current'Range (2) loop
            if Current (Row, Col) /= Goal (Row, Col) then
               All_Differences := @ + 1;
            end if;
            if Current (Row, Col) = Goal (Row, Col)
              or else Current (Row, Col) = Damaged
            then
               IO.Put ('.');
            else
               Serious_Differences := @ + 1;
               IO.Put (Representation (Goal (Row, Col)));
            end if;
         end loop;
         IO.New_Line;
      end loop;
      IO.Put_Line ("All differences:" & All_Differences'Image);
      IO.Put_Line ("Fatal differences:" & Serious_Differences'Image);
      if Serious_Differences = 0 then
         IO.Put_Line ("VALID!!!");
      end if;
   end Put_Difference;

   Puzzle : constant Puzzle_Mainboard := Read_Input ("input.txt");

   type Price_Number is range 0 .. 2 ** 64 - 1;

   function Price
     (Current_Tile : Tile; Row_Offset, Col_Offset : Natural)
      return Price_Number
   is ((declare
          Position_Factor : constant Price_Number :=
            1 + Price_Number (Row_Offset) + 1_000 * Price_Number (Col_Offset);
        begin
          (case Current_Tile is
             when Vertical              => Position_Factor * 2,

             when Horizontal            => Position_Factor * 3,

             when Below_Right           => Position_Factor * 5,

             when Below_Left            => Position_Factor * 7,

             when Above_Right           => Position_Factor * 11,

             when Above_Left            => Position_Factor * 13,

             when Obstruction | Damaged => 0)));

   function Price (Board : Mainboard) return Price_Number is
      Result : Price_Number := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            Result := @ + Price (Board (Row, Col), Row - 1, Col - 1);
         end loop;
      end loop;
      return Result;
   end Price;

   First_Price_Example : constant Mainboard (1 .. 3, 1 .. 3) :=
     [[Below_Right, Horizontal, Below_Left],
      [Vertical, Obstruction, Vertical],
      [Above_Right, Horizontal, Above_Left]];

   subtype Diff is Integer range -1 .. 1;

   type Offset is record
      DRow, DCol : Diff;
   end record;

   type Direction is (Above, Below, Left, Right);

   Opposite : constant array (Direction) of Direction :=
     [Above => Below, Below => Above, Left => Right, Right => Left];

   Dir_Offset : constant array (Direction) of Offset :=
     [Above => (-1, 0), Below => (1, 0), Left => (0, -1), Right => (0, 1)];

   function Neighbor_To
     (Dir : Direction; Board : Mainboard; Row, Col : Positive) return Tile
   is
      Diff  : constant Offset := Dir_Offset (Dir);
      N_Row : constant Natural := Row + Diff.DRow;
      N_Col : constant Natural := Col + Diff.DCol;
   begin
      return Board (N_Row, N_Col);
   end Neighbor_To;

   type Channel is array (1 .. 2) of Direction;

   Tile_Channels : constant array (Desirable_Tile) of Channel :=
     [Vertical    => [Above, Below],
      Horizontal  => [Left, Right],
      Above_Left  => [Above, Left],
      Above_Right => [Above, Right],
      Below_Left  => [Below, Left],
      Below_Right => [Below, Right]];

   function Is_On_Board (Board : Mainboard; Row, Col : Natural) return Boolean
   is (Row in Board'Range (1) and then Col in Board'Range (2));

   function Is_On_Board
     (Board : Mainboard; Row, Col : Natural; Dir : Direction) return Boolean
   is (Row + Dir_Offset (Dir).DRow in Board'Range (1)
       and then Col + Dir_Offset (Dir).DCol in Board'Range (2));

   function Neighbor_Conflicts_With
     (Board     : Mainboard;
      Row, Col  : Positive;
      Dir       : Direction;
      Candidate : Desirable_Tile;
      Debugging : Boolean := False) return Boolean
   is
      --  candidate information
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
         return False;
      end if;
      if Debugging then
         IO.Put_Line
           (Dir'Image
            & Row'Image
            & Col'Image
            & " ->"
            & N_Row'Image
            & N_Col'Image);
         IO.Put_Line
           ("Conflicts: Desirable? "
            & N_Row'Image
            & N_Col'Image
            & Board (N_Row, N_Col)'Image);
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
            if Debugging then
               IO.Put_Line
                 ("   "
                  & Dir'Image
                  & Row'Image
                  & Col'Image
                  & " ->"
                  & N_Row'Image
                  & N_Col'Image
                  & " "
                  & Neighbor'Image);
            end if;
            --  if Neighbor_To's channel would take us to the candidate,
            --  and neither of its directions is the opposite
            --  of either of the candidate's directions,
            --  then this conflicts
            if Debugging then
               IO.Put_Line
                 ("      " & C_Dir_1'Image & C_Row_1'Image & C_Col_1'Image);
               IO.Put_Line
                 ("      " & C_Dir_2'Image & C_Row_2'Image & C_Col_2'Image);
               IO.Put_Line
                 ("      " & N_Dir_1'Image & N_Row_1'Image & N_Col_1'Image);
               IO.Put_Line
                 ("      " & N_Dir_2'Image & N_Row_2'Image & N_Col_2'Image);
            end if;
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

   function Channel_Obstructed
     (Board     : Mainboard;
      Row, Col  : Positive;
      Dir       : Direction;
      Candidate : Tile) return Boolean
   is (not Is_On_Board (Board, Row, Col, Dir)
       or else
         Board (Row + Dir_Offset (Dir).DRow, Col + Dir_Offset (Dir).DCol)
         = Obstruction);

   procedure Try_To_Fix_Tile
     (Board : in out Mainboard; Row, Col : Positive; Changed : in out Boolean)
   is
      Num_Valid_Candidates : Natural := 0;
      Last_Valid_Candidate : Tile := Obstruction;
   begin
      for Candidate in Desirable_Tile loop
         declare
            Candidate_Channel : constant Channel := Tile_Channels (Candidate);
            Dir_1             : constant Direction := Candidate_Channel (1);
            Dir_2             : constant Direction := Candidate_Channel (2);
            Row_1             : constant Natural :=
              Row + Dir_Offset (Dir_1).DRow;
            Col_1             : constant Natural :=
              Col + Dir_Offset (Dir_1).DCol;
            Row_2             : constant Natural :=
              Row + Dir_Offset (Dir_2).DRow;
            Col_2             : constant Natural :=
              Col + Dir_Offset (Dir_2).DCol;
         begin
            --  make sure we're in range
            if not (Is_On_Board (Board, Row_1, Col_1)
                    and then Is_On_Board (Board, Row_2, Col_2))
            then
               goto Continue;
            end if;
            --  make sure channels are not obstructed
            if Channel_Obstructed (Board, Row, Col, Dir_1, Candidate)
              or else Channel_Obstructed (Board, Row, Col, Dir_2, Candidate)
            then
               goto Continue;
            end if;
            --  make sure neighbors' channels don't conflict
            for Dir in Direction loop
               if Neighbor_Conflicts_With (Board, Row, Col, Dir, Candidate)
               then
                  goto Continue;
               end if;
            end loop;
            --  if we reach this, then this is a valid candidate
            Num_Valid_Candidates := @ + 1;
            Last_Valid_Candidate := Candidate;
         end;
         <<Continue>>
      end loop;
      if Num_Valid_Candidates = 1 then
         Board (Row, Col) := Last_Valid_Candidate;
         Changed := True;
      end if;
   end Try_To_Fix_Tile;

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

   type Location is record
      Row, Col : Positive;
   end record;

   function "<" (Left, Right : Location) return Boolean
   is (Left.Row < Right.Row
       or else (Left.Row = Right.Row and then Left.Col < Right.Col));

   package Location_To_Tile_Maps is new
     Ada.Containers.Ordered_Maps (Key_Type => Location, Element_Type => Tile);
   subtype Location_To_Tile_Map is Location_To_Tile_Maps.Map;

   function "<" (Left, Right : Location_To_Tile_Map) return Boolean is
      use Location_To_Tile_Maps;
   begin
      if Left.Length < Right.Length then
         return True;
      elsif Left.Length > Right.Length then
         return False;
      else
         declare
            Left_Cursor  : Cursor := Left.Iterate.First;
            Right_Cursor : Cursor := Right.Iterate.First;
         begin
            while Left_Cursor /= No_Element and then Right_Cursor /= No_Element
            loop
               if Key (Left_Cursor) < Key (Right_Cursor) then
                  return True;
               elsif Key (Right_Cursor) < Key (Left_Cursor) then
                  return False;
               elsif Element (Left_Cursor) < Element (Right_Cursor) then
                  return True;
               elsif Element (Left_Cursor) > Element (Right_Cursor) then
                  return False;
               end if;
               Next (Left_Cursor);
               Next (Right_Cursor);
            end loop;
         end;
      end if;
      --  at this point they're equal
      return False;
   end "<";

   type Explorer (Min_Row, Max_Row, Min_Col, Max_Col : Positive) is record
      Num_Damaged : Natural;
      Position    : Location;
      Board       : Mainboard (Min_Row .. Max_Row, Min_Col .. Max_Col);
   end record;

   function "<" (Left, Right : Explorer) return Boolean
   is (Left.Num_Damaged < Right.Num_Damaged
       or else
         (Left.Num_Damaged < Right.Num_Damaged
          and then Left.Position < Right.Position)
       or else
         (Left.Num_Damaged = Right.Num_Damaged
          and then Left.Position = Right.Position
          and then Left.Board < Right.Board));

   function Count_Num_Damaged (Board : Mainboard) return Natural is
      Result : Natural := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            if Board (Row, Col) = Damaged then
               Result := @ + 1;
            end if;
         end loop;
      end loop;
      return Result;
   end Count_Num_Damaged;

   package Location_Queue_Interfaces is new
     Ada.Containers.Synchronized_Queue_Interfaces (Element_Type => Location);
   package Location_Queues is new
     Ada.Containers.Unbounded_Synchronized_Queues
       (Queue_Interfaces => Location_Queue_Interfaces);
   subtype Location_Queue is Location_Queues.Queue;

   package Location_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Location);
   subtype Location_Set is Location_Sets.Set;

   Invalid_Start : exception;

   function Damaged_Subboard
     (Board : Mainboard; Row, Col : Positive) return Mainboard
   is
      To_Do             : Location_Queue;
      Visited           : Location_Set;
      Max_Row, Max_Col  : Positive := Positive'First;
      Min_Row, Min_Col  : Positive := Positive'Last;
      Subboard_Expanded : Boolean := True;
   begin
      --  IO.Put_Line ("Looking for damaged subboard at" & Row'Image & Col'Image);
      if Board (Row, Col) /= Damaged then
         raise Invalid_Start;
      end if;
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
      --  IO.Put_Line ("Subboard expands from");
      --  IO.Put_Line ("Min, max row" & Min_Row'Image & Max_Row'Image);
      --  IO.Put_Line ("Min, max col" & Min_Col'Image & Max_Col'Image);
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
      --  IO.Put_Line ("Subboard expands to");
      --  IO.Put_Line ("Min, max row" & Min_Row'Image & Max_Row'Image);
      --  IO.Put_Line ("Min, max col" & Min_Col'Image & Max_Col'Image);
      --  Min_Row := Natural'Max (1, Min_Row - 1);
      --  Min_Col := Natural'Max (1, Min_Col - 1);
      --  Max_Row := Natural'Min (Board'Last (1), Max_Row + 1);
      --  Max_Col := Natural'Min (Board'Last (1), Max_Col + 1);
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

   function Count_All_Damage (Board : Mainboard) return Natural is
      Result : Natural := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            if Board (Row, Col) = Damaged then
               Result := @ + 1;
            end if;
         end loop;
      end loop;
      return Result;
   end Count_All_Damage;

   function Count_Local_Damage
     (Board : Mainboard; Row, Col : Positive) return Natural
   is
      Result  : Natural := 0;
      To_Do   : Location_Queue;
      Visited : Location_Set;
   begin
      if Board (Row, Col) /= Damaged then
         raise Invalid_Start;
      end if;
      To_Do.Enqueue ((Row, Col));
      Visited.Insert ((Row, Col));
      while Natural (To_Do.Current_Use) > 0 loop
         declare
            Current : Location;
         begin
            To_Do.Dequeue (Current);
            Result := @ + 1;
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
      return Result;
   end Count_Local_Damage;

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

   function Has_Cycle (Board : Mainboard) return Boolean is
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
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

   function Only_One_Cycle (Board : Mainboard) return Boolean is
      Already_Visited : array (Board'Range (1), Board'Range (2)) of Boolean :=
        [others => [others => False]];
      Row             : Natural := 1;
      Col             : Natural := 1;
      Dir             : Direction := Tile_Channels (Board (1, 1)) (1);
      Number_To_Hit   : Natural := 1;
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
            IO.Put_Line
              ("Came back to origin after"
               & Visited'Image
               & " but needed to visit"
               & Number_To_Hit'Image);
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

   function Local_Fill
     (Board : Mainboard; Row, Col : Positive) return Mainboard
   is
      Result : Mainboard (Board'Range (1), Board'Range (2)) := Board;

      Damaged_Area : constant Mainboard := Damaged_Subboard (Board, Row, Col);
      Num_Damaged  : constant Natural := Count_Num_Damaged (Damaged_Area);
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
      To_Do : Explorer_Queue;

      package Board_Sets is new
        Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Mainboard);
      subtype Board_Set is Board_Sets.Set;
      Visited : Board_Set;

      Iterations : Natural := 0;

      --  Goal      : Mainboard (Damaged_Area'Range (1), Damaged_Area'Range (2)) :=
      --    Read_Input
      --      (if Row = 3 and Col = 113 then "test.txt" else "first_test.txt");
      Debugging : Boolean := False; --  Row = 3 and then Col = 118;

      Min_Damage : Natural := 8;

   begin

      IO.Put_Line ("Local fill at" & Row'Image & Col'Image);

      if Debugging then
         Put_Board (Damaged_Area);
         IO.Put_Line ("Damaged tiles:" & Num_Damaged'Image);
      end if;

      --  IO.Put_Line ("===GOAL===");
      --  Put_Board (Goal);
      --  IO.Put_Line ("===    ===");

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
        (This_Explorer'
           (Min_Row,
            Max_Row,
            Min_Col,
            Max_Col,
            Count_All_Damage (Damaged_Area),
            (Row, Col),
            Damaged_Area));
      loop
         --  IO.Put_Line ("Considering" & To_Do.Current_Use'Image);
         To_Do.Dequeue (Current);
         if Current.Num_Damaged < Min_Damage then
            Min_Damage := Current.Num_Damaged;
         --     IO.Put_Line ("Min damage now" & Min_Damage'Image);
         --     Put_Board (Current.Board);
         --     IO.New_Line;

         end if;
         if Visited.Contains (Current.Board) then
            goto Next_Explorer;
         end if;
         Visited.Insert (Current.Board);
         if Debugging then
            IO.Put_Line ("=========");
            IO.Put_Line
              ("Considering "
               & Current.Position.Row'Image
               & Current.Position.Col'Image
               & " with"
               & Current.Num_Damaged'Image
               & " damaged");
            Put_Board (Current.Board);
         end if;
         Iterations := @ + 1;
         if Iterations mod 100 = 0 then
            IO.Put_Line ("Considered" & Iterations'Image & " possibilities");
         end if;
         --  if Debugging and then Iterations > 20_000 then
         --     return Current.Board;
         --  end if;
         if Current.Num_Damaged = 0 then
            declare
               Test_Board : Mainboard := Board;
            begin
               for Row in Min_Row .. Max_Row loop
                  for Col in Min_Col .. Max_Col loop
                     Test_Board (Row, Col) := Current.Board (Row, Col);
                  end loop;
               end loop;
               if Only_One_Cycle (Test_Board) then
                  exit;
               end if;
            end;
            goto Next_Explorer;
         end if;
         for Candidate in Desirable_Tile loop
            for Dir in Direction loop
               if Is_On_Board
                    (Current.Board,
                     Current.Position.Row,
                     Current.Position.Col,
                     Dir)
                 and then
                   Neighbor_Conflicts_With
                     (Current.Board,
                      Current.Position.Row,
                      Current.Position.Col,
                      Dir,
                      Candidate)
               then
                  goto Next_Candidate;
               end if;
            end loop;
            if Debugging then
               IO.Put_Line (Candidate'Image & " survived conflicts");
            end if;
            for Dir of Tile_Channels (Candidate) loop
               if Channel_Obstructed
                    (Board,
                     Current.Position.Row,
                     Current.Position.Col,
                     Dir,
                     Candidate)
               then
                  goto Next_Candidate;
               end if;
            end loop;
            if Debugging then
               IO.Put_Line (Candidate'Image & " survived obstructions");
            end if;
            declare
               Next : This_Explorer := Current;
            begin
               Next.Board (Current.Position.Row, Current.Position.Col) :=
                 Candidate;
               if Damaged_Area'First (1) /= Board'First (1)
                 or else Damaged_Area'First (2) /= Board'First (2)
                 or else Damaged_Area'Last (1) /= Board'Last (1)
                 or else Damaged_Area'Last (2) /= Board'Last (2)
               then
                  if Has_Cycle (Next.Board) then
                     goto Next_Candidate;
                  end if;
               end if;
               if Debugging then
                  IO.Put_Line (Candidate'Image & " passed cycle");
               end if;
               Next.Num_Damaged := @ - 1;
               if Debugging then
                  IO.Put_Line ("damage down to" & Next.Num_Damaged'Image);
               end if;
               if Next.Num_Damaged = 0 then
                  if Damaged_Area'First (1) /= Board'First (1)
                    or else Damaged_Area'First (2) /= Board'First (2)
                    or else Damaged_Area'Last (1) /= Board'Last (1)
                    or else Damaged_Area'Last (2) /= Board'Last (2)
                  then
                     if not Has_Cycle (Next.Board) then
                        IO.Put_Line ("Queuing 1");
                        To_Do.Enqueue (Next);
                     end if;
                  else
                     IO.Put_Line ("B" & Only_One_Cycle (Next.Board)'Image);
                     Put_Board (Next.Board);
                     if Only_One_Cycle (Next.Board) then
                        IO.Put_Line ("Queuing 2");
                        To_Do.Enqueue (Next);
                     end if;
                  end if;
               end if;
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
      --  Debugging := True;
      if Debugging then
         IO.Put_Line ("Finished");
         Put_Board (Current.Board);
      end if;
      for Row in Min_Row .. Max_Row loop
         for Col in Min_Col .. Max_Col loop
            Result (Row, Col) := Current.Board (Row, Col);
         end loop;
      end loop;
      return Result;
   end Local_Fill;

   function Global_Fill (Board : Mainboard) return Mainboard is
      Result : Mainboard (Board'Range (1), Board'Range (2)) := Board;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            if Result (Row, Col) = Damaged then
               Result := Local_Fill (Result, Row, Col);
            end if;
         end loop;
      end loop;
      return Result;
   end Global_Fill;

   Medium_Example : constant Mainboard (1 .. 6, 1 .. 6) :=
     [[4 => Obstruction, others => Damaged],
      [others => Damaged],
      [1 | 5 => Below_Right, others => Damaged],
      [1 => Above_Right, 4 => Below_Left, others => Damaged],
      [others => Damaged],
      [4 => Obstruction, others => Damaged]];

   Larger_Example : constant Mainboard (1 .. 10, 1 .. 10) :=
     [[others => Damaged],
      [2 | 7 => Vertical, 4 => Below_Right, others => Damaged],
      [3 => Vertical, 8 => Horizontal, others => Damaged],
      [4      => Above_Right,
       6      => Below_Right,
       7      => Horizontal,
       10     => Above_Left,
       others => Damaged],
      [1 => Above_Right, 5 => Obstruction, 9 => Horizontal, others => Damaged],
      [6 => Horizontal, 10 => Vertical, others => Damaged],
      [3      => Below_Left,
       4      => Obstruction,
       5      => Above_Right,
       8      => Vertical,
       others => Damaged],
      [1 => Vertical, others => Damaged],
      [3 | 4 => Vertical, 7 | 9 => Horizontal, others => Damaged],
      [others => Damaged]];

begin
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
      Filled_Board            : constant Mainboard :=
        Filled_By_Immediate_Compulsion (Puzzle);
      Test_Solution           : constant Mainboard := Read_Input ("test.txt");
      --  First_Filled_Board : constant Mainboard :=
      --    Local_Fill (Filled_Board, 3, 13);
      --  More_Filled_Board : constant Mainboard :=
      --    Local_Fill (Filled_Board, 6, 72);
      Completely_Filled_Board : constant Mainboard :=
        Global_Fill (Filled_Board);
      Num_Damaged             : Natural := Count_Num_Damaged (Filled_Board);
   begin
      --  Put_Board (More_Filled_Board);
      IO.Put_Line ("Puzzle would cost" & Price (Filled_Board)'Image);
      IO.Put_Line ("There are" & Num_Damaged'Image & " damaged tiles");
      IO.Put_Line
        ("Around (4,2) there are"
         & Count_Local_Damage (Filled_Board, 4, 2)'Image
         & " damaged tiles");
      --  Put_Board (Completely_Filled_Board);
      --  IO.Put_Line
      --    ("Test solution has cycle? "
      --     & Boolean'Image (Only_One_Cycle (Test_Solution)));
      IO.Put_Line (Only_One_Cycle (Completely_Filled_Board)'Image);
      IO.Put_Line
        ("It would take"
         & Price (Completely_Filled_Board)'Image
         & " to print the entire board");
   end;

end Day09;
