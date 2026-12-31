--  2026 Advent of Code in Ada, day 06: Obscured Airfield

pragma Ada_2022;

with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Text_IO;

procedure Day06 is

   package IO renames Ada.Text_IO;
   package Positive_IO is new IO.Integer_IO (Num => Positive);

   --  ----------------------------------------------------------------------
   --  SECTION essential constants and types
   --  ----------------------------------------------------------------------

   Doing_Example : constant Boolean := False;

   package Positive_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Positive);
   subtype Positive_Set is Positive_Sets.Set;
   Empty_Set : Positive_Set;

   package Positive_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Positive,
        Element_Type => Positive_Set,
        "="          => Positive_Sets."=");
   subtype Positive_Map is Positive_Maps.Map;

   type Location is record
      Row, Col : Positive;
   end record;

   Bad_Value : exception;

   type Untangled_Wires is
     array (Integer range <>, Integer range <>) of Positive;

   function Find (Value : Positive; Grid : Untangled_Wires) return Location is
   begin
      for Row in Grid'Range (1) loop
         for Col in Grid'Range (2) loop
            if Grid (Row, Col) = Value then
               return Location'(Row, Col);
            end if;
         end loop;
      end loop;
      raise Bad_Value with Value'Image;
   end Find;
   --  find Value in Grid and return its Location

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   function Read_Input return Positive_Map is
      Input    : IO.File_Type;
      Result   : Positive_Map;
      Filename : constant String :=
        (if Doing_Example then "example.txt" else "input.txt");
   begin
      IO.Open (Input, IO.In_File, Filename);
      while not IO.End_Of_File (Input) loop
         declare
            Line           : constant String := IO.Get_Line (Input);
            Position       : Positive := 1;
            Source, Target : Positive;
         begin
            Positive_IO.Get (Line, Source, Position);
            if not Result.Contains (Source) then
               Result.Insert (Source, Empty_Set);
            end if;
            while Position < Line'Last loop
               Positive_IO.Get
                 (Line (Position + 2 .. Line'Last), Target, Position);
               Result (Source).Insert (Target);
               if Result.Contains (Target) then
                  Result (Target).Insert (Source);
               else
                  Result.Insert (Target, [Source]);
               end if;
            end loop;
         end;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   procedure Put_Grid (Grid : Untangled_Wires) is
   begin
      for Row in Grid'Range (1) loop
         for Col in Grid'Range (2) loop
            Positive_IO.Put (Grid (Row, Col), 5);
         end loop;
         IO.New_Line;
      end loop;
   end Put_Grid;
   --  proved useful when debugging

   pragma Unreferenced (Put_Grid);

   Tangle : constant Positive_Map := Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION node Classification / Identification
   --  ----------------------------------------------------------------------

   type Classification is record
      Corners, Edge_Points, Interior_Points : Positive_Set;
   end record;
   --

   Wrecked_Connections : exception;

   function Idenfity_Node_Type (Tangle : Positive_Map) return Classification is
      Result      : Classification;
      Location    : Positive;
      Connections : Natural;
   begin
      for Cursor in Tangle.Iterate loop
         Location := Positive_Maps.Key (Cursor);
         Connections := Natural (Positive_Maps.Element (Cursor).Length);
         case Connections is
            when 0 | 2  =>
               Result.Corners.Insert (Location);

            when 3      =>
               Result.Edge_Points.Insert (Location);

            when 4      =>
               Result.Interior_Points.Insert (Location);

            when others =>
               raise Wrecked_Connections
                 with
                   Location'Image
                   & " has"
                   & Connections'Image
                   & " connections";

         end case;
      end loop;
      return Result;
   end Idenfity_Node_Type;
   --  sorts nodes coarsely into its respective type

   Invalid_Direction : exception;
   --  should never be raised, but if it is, then both dimensions of a "nudge"
   --  of a location has been assigned a value other than -1 or 1 in both

   --  ----------------------------------------------------------------------
   --  SECTION attempt to untangle recursively (currently broken)
   --  ----------------------------------------------------------------------

   procedure Insert (Outer : in out Untangled_Wires; Inner : Untangled_Wires)
   is
      Transpose : constant Boolean :=
        not (Tangle (Inner (1, 2)).Contains (Outer (1, 2))
             and then Tangle (Inner (2, 1)).Contains (Outer (2, 1)));
   begin
      for Row in Inner'Range (1) loop
         for Col in Inner'Range (2) loop
            if Transpose then
               Outer (Col + 1, Row + 1) := Inner (Row, Col);
            else
               Outer (Row + 1, Col + 1) := Inner (Row, Col);
            end if;
         end loop;
      end loop;
   end Insert;
   --  embeds Inner into Outer, starting at location (2,2)

   function Untangle_Recursive
     --  BROKEN; produces incorrect map
     --  with correct center
     (Original_Tangle : Positive_Map;
      Node_Types      : Classification;
      First, Second   : Positive;
      Length          : Positive) return Untangled_Wires
   is
      Result     : Untangled_Wires (1 .. Length, 1 .. Length);
      Tangle     : Positive_Map := Original_Tangle;
      Current    : Positive := Second;
      Done       : Positive_Set;
      Col, Row   : Positive;
      DCol, DRow : Integer;
      function Is_Bad_Continuation (Number : Positive) return Boolean
      is (Number = First
          or else Done.Contains (Number)
          or else Node_Types.Interior_Points.Contains (Number));
      function Is_Good_Continuation (Number : Positive) return Boolean
      is (not Is_Bad_Continuation (Number));
   begin
      Result (1, 1) := First;
      if Length = 1 then
         return Result;
      end if;
      Result (2, 1) := Second;
      Done.Insert (First);
      Done.Insert (Second);
      Col := 1;
      Row := 3;
      DCol := 0;
      DRow := 1;
      Outer : loop
         Inner : for Connection of Original_Tangle (Current) loop
            if Natural (Done.Length) = (Length - 1) * 4 then
               exit Outer;
            end if;
            if Is_Good_Continuation (Connection) then
               Current := Connection;
               Result (Row, Col) := Current;
               Done.Insert (Current);
               if Node_Types.Corners.Contains (Current) then
                  if DRow = 1 then
                     DRow := 0;
                     DCol := 1;
                  elsif DCol = 1 then
                     DCol := 0;
                     DRow := -1;
                  elsif DRow = -1 then
                     DCol := -1;
                     DRow := 0;
                  elsif DCol = -1 then
                     exit Outer;
                  else
                     raise Invalid_Direction with DCol'Image & DRow'Image;
                  end if;
               end if;
               Col := @ + DCol;
               Row := @ + DRow;
               exit Inner;
            end if;
         end loop Inner;
      end loop Outer;
      for Node of Done loop
         Tangle.Delete (Node);
         for Map of Tangle loop
            Map.Exclude (Node);
         end loop;
      end loop;
      if not Tangle.Is_Empty then
         if Length = 3 then
            Result (2, 2) := Tangle.First_Key;
         else
            declare
               Temp       : Untangled_Wires (1 .. Length - 2, 1 .. Length - 2);
               New_First  : constant Positive :=
                 Original_Tangle (Result (1, 2)).Intersection
                   (Original_Tangle (Result (2, 1)))
                   .Difference ([(Result (1, 1))])
                   .First_Element;
               New_Second : constant Positive :=
                 Original_Tangle (Result (1, 3)).Intersection
                   (Original_Tangle (New_First))
                   .Difference ([Result (1, 2)])
                   .First_Element;
            begin
               Temp :=
                 Untangle_Recursive
                   (Tangle,
                    Idenfity_Node_Type (Tangle),
                    New_First,
                    New_Second,
                    Length - 2);
               Insert (Result, Temp);
            end;
         end if;
      end if;
      return Result;
   end Untangle_Recursive;

   --  ----------------------------------------------------------------------
   --  SECTION attempt to untangle iteratively, via classification
   --  ----------------------------------------------------------------------

   Classified_Nodes : constant Classification := Idenfity_Node_Type (Tangle);
   Grid_Length      : constant Positive :=
     Positive (Classified_Nodes.Edge_Points.Length) / 4 + 2;

   function Untangle_With_Classification
     (Neighbors : Positive_Map; Node_Type : Classification)
      return Untangled_Wires
   is
      Result : Untangled_Wires (1 .. Grid_Length, 1 .. Grid_Length);
   begin
      Result (1, 1) := Node_Type.Corners.First_Element;
      Result (1, 2) := Neighbors (Result (1, 1)).First_Element;
      --  get the top edge
      for Col in 3 .. Result'Last (2) loop
         declare
            Current    : constant Positive := Result (1, Col - 1);
            Candidates : Positive_Set :=
              Neighbors (Current).Intersection (Node_Type.Edge_Points)
                .Difference ([Result (1, Col - 2)]);
         begin
            if Candidates.Is_Empty then
               Candidates :=
                 Neighbors (Current).Intersection (Node_Type.Corners);
            end if;
            Result (1, Col) := Candidates.First_Element;
         end;
      end loop;
      --  fill in the rest by looking backwards
      for Row in 2 .. Result'Last (1) loop
         Result (Row, 1) :=
           (if Row = 2
            then
              Neighbors (Result (Row - 1, 1)).Difference ([Result (1, 2)])
                .First_Element
            else
              Neighbors (Result (Row - 1, 1)).Difference
                ([Result (Row - 2, 1), Result (Row - 1, 2)])
                .First_Element);
         for Col in 2 .. Result'Last (2) loop
            Result (Row, Col) :=
              Neighbors (Result (Row, Col - 1)).Intersection
                (Neighbors (Result (Row - 1, Col)))
                .Difference ([Result (Row - 1, Col - 1)])
                .First_Element;
         end loop;
      end loop;
      return Result;
   end Untangle_With_Classification;
   --  untangles by determining the top edge, then for each column
   --  working out the first element of that column, then working out the rest
   --  by looking up and left

   --  Untangled : Untangled_Wires (1 .. Grid_Length, 1 .. Grid_Length) :=
   --    Untangle_With_Classification (Tangle, Classified_Nodes);

   First_Corner   : constant Positive :=
     Classified_Nodes.Corners.First_Element;
   First_Neighbor : constant Positive := Tangle (First_Corner).First_Element;
   Rec_Untangled  :
     constant Untangled_Wires (1 .. Grid_Length, 1 .. Grid_Length) :=
       Untangle_Recursive
         (Tangle, Classified_Nodes, First_Corner, First_Neighbor, Grid_Length);
   Iter_Untangled : constant Untangled_Wires :=
     Untangle_With_Classification (Tangle, Classified_Nodes);

   --  ----------------------------------------------------------------------
   --  SECTION part 2: geometric transformations to orient grid correctly
   --  ----------------------------------------------------------------------

   function Flipped_Horizontally
     (Input : Untangled_Wires) return Untangled_Wires
   is
      Result : Untangled_Wires (Input'Range (1), Input'Range (2));
   begin
      for Row in Input'Range (1) loop
         for Col in reverse Input'Range (2) loop
            Result (Row, Result'Last (2) - Col + 1) := Input (Row, Col);
         end loop;
      end loop;
      return Result;
   end Flipped_Horizontally;

   function Flipped_Vertically (Input : Untangled_Wires) return Untangled_Wires
   is
      Result : Untangled_Wires (Input'Range (1), Input'Range (2));
   begin
      for Row in Input'Range (1) loop
         for Col in reverse Input'Range (2) loop
            Result (Result'Last (1) - Row + 1, Col) := Input (Row, Col);
         end loop;
      end loop;
      return Result;
   end Flipped_Vertically;

   function Rotate_Right (Input : Untangled_Wires) return Untangled_Wires is
      Result : Untangled_Wires (Input'Range (2), Input'Range (1));
   begin
      for Row in Input'Range (1) loop
         for Col in Input'Range (2) loop
            Result (Col, Row) := Input (Input'Last (1) - Row + 1, Col);
         end loop;
      end loop;
      return Result;
   end Rotate_Right;

   type Location_Diff is record
      DRow, DCol : Integer;
   end record;

   procedure Reposition_Grid (Grid : Untangled_Wires) is
      Untangled : Untangled_Wires := Grid;

      --  positions of lights 1, 2, and 3
      P1 : Location := Find (1, Untangled);
      P2 : Location := Find (2, Untangled);
      P3 : Location := Find (3, Untangled);

      --  current offsets from lights 1 to 2, 1 to 3, and 2 to 3
      Diff_12 : Location_Diff := (P1.Row - P2.Row, P1.Col - P2.Col);
      Diff_13 : Location_Diff := (P1.Row - P3.Row, P1.Col - P3.Col);
      Diff_23 : Location_Diff := (P2.Row - P3.Row, P2.Col - P3.Col);

      --  desired offsets from lights 1 to 2, 1 to 3, and 2 to 3
      Expectation_12 : constant Location_Diff := (18, -29);
      Expectation_13 : constant Location_Diff := (-9, -5);
      Expectation_23 : constant Location_Diff := (-27, 24);

   begin
      --  i check all of the following in case some of the values are the same

      --  try a rotation if necessary
      --  NOTE: my data didn't require rotation, so
      --  i may have done something wrong here for the general case
      if abs (Diff_12.DRow) /= abs (Expectation_12.DRow)
        or else abs (Diff_12.DCol) /= abs (Expectation_12.DCol)
        or else abs (Diff_13.DRow) /= abs (Expectation_13.DRow)
        or else abs (Diff_13.DCol) /= abs (Expectation_13.DCol)
        or else abs (Diff_23.DRow) /= abs (Expectation_23.DRow)
        or else abs (Diff_23.DCol) /= abs (Expectation_23.DCol)
      then
         Untangled := Rotate_Right (Untangled);
         P1 := Find (1, Untangled);
         P2 := Find (2, Untangled);
         P3 := Find (3, Untangled);
         Diff_12 := (P1.Row - P2.Row, P1.Col - P2.Col);
         Diff_13 := (P1.Row - P3.Row, P1.Col - P3.Col);
         Diff_23 := (P2.Row - P3.Row, P2.Col - P3.Col);
      end if;

      --  try a vertical flip if necessary
      if Diff_12.DRow * Expectation_12.DRow < 0 then
         Untangled := Flipped_Vertically (Untangled);
         P1 := Find (1, Untangled);
         P2 := Find (2, Untangled);
         P3 := Find (3, Untangled);
         Diff_12 := (P1.Row - P2.Row, P1.Col - P2.Col);
         Diff_13 := (P1.Row - P3.Row, P1.Col - P3.Col);
         Diff_23 := (P2.Row - P3.Row, P2.Col - P3.Col);
      end if;

      --  try a horizontal flip if necessary
      if Diff_12.DCol * Expectation_12.DCol < 0 then
         Untangled := Flipped_Horizontally (Untangled);
         P1 := Find (1, Untangled);
         P2 := Find (2, Untangled);
         P3 := Find (3, Untangled);
         Diff_12 := (P1.Row - P2.Row, P1.Col - P2.Col);
         Diff_13 := (P1.Row - P3.Row, P1.Col - P3.Col);
         Diff_23 := (P2.Row - P3.Row, P2.Col - P3.Col);
      end if;

      --  now we hope everyone's in the right place...
      P1 := Find (1, Untangled);
      P2 := Find (2, Untangled);
      P3 := Find (3, Untangled);
      declare
         Row_Offset : constant Integer := P1.Row - 47;
         Col_Offset : constant Integer := P1.Col - 30;
         P2026      : constant Location := Find (2026, Untangled);
      begin
         IO.Put_Line
           ("the light with id 2026 has coordinates"
            & Integer'Image (P2026.Row - Row_Offset)
            & ","
            & Integer'Image (P2026.Col - Col_Offset));
      end;
   end Reposition_Grid;

begin
   --  part 1
   IO.Put_Line
     ("Middle light's ID is"
      & Rec_Untangled (Grid_Length / 2 + 1, Grid_Length / 2 + 1)'Image);
   --  part 2, recursively
   IO.Put_Line ("Part 2, done recursively");
   Reposition_Grid (Rec_Untangled);
   IO.Put_Line ("Part 2, done iteratively");
   Reposition_Grid (Iter_Untangled);
end Day06;
