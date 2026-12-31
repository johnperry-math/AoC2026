--  2026 Advent of Code in Ada, day 02: Fulminating Farmland

pragma Ada_2022;

with Ada.Text_IO;

procedure Day02 is

   package IO renames Ada.Text_IO;

   --  ----------------------------------------------------------------------
   --  SECTION essential types and constants
   --  ----------------------------------------------------------------------

   --  ----------------------------------------------------------------------
   --  SUBSECTION types
   --  ----------------------------------------------------------------------

   type Steps is (Red, Orange, Yellow, Green, Blue, Violet);

   type Waypoints is array (Positive range <>) of Steps;

   --  ----------------------------------------------------------------------
   --  SUBSECTION examples from puzzle
   --  ----------------------------------------------------------------------

   Example_1 : constant Waypoints := [Orange, Blue, Blue, Violet, Blue];

   Example_2_1 : constant Waypoints := [Red, Yellow, Blue, Red, Yellow, Blue];
   Example_2_2 : constant Waypoints :=
     [Violet, Red, Violet, Blue, Violet, Green];
   Example_2_3 : constant Waypoints :=
     [Green,
      Red,
      Orange,
      Orange,
      Violet,
      Yellow,
      Yellow,
      Orange,
      Yellow,
      Orange];
   Example_2_4 : constant Waypoints :=
     [Red,
      Orange,
      Yellow,
      Green,
      Blue,
      Violet,
      Red,
      Orange,
      Yellow,
      Green,
      Blue,
      Violet,
      Red,
      Orange,
      Yellow,
      Green,
      Blue,
      Violet];

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   Invalid_Waypoint : exception;

   function Read_Input return Waypoints is
      Input : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      declare
         Line   : constant String := IO.Get_Line (Input);
         Result : Waypoints (Line'Range);
      begin
         for Ith in Line'Range loop
            Result (Ith) :=
              (case Line (Ith) is
                 when 'r'    => Red,
                 when 'o'    => Orange,
                 when 'y'    => Yellow,
                 when 'g'    => Green,
                 when 'b'    => Blue,
                 when 'v'    => Violet,
                 when others => raise Invalid_Waypoint);
         end loop;
         IO.Close (Input);
         return Result;
      end;
   end Read_Input;

   Instructions : constant Waypoints := Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION part 1
   --  ----------------------------------------------------------------------

   function Distance_Robot_Travels (Instructions : Waypoints) return Natural is
      Result   : Natural := 0;
      Position : Steps := Red;
      --  starting at a red waypoint
   begin
      for Instruction of Instructions loop
         if Instruction = Position then
            Result := @ + 6;
         elsif Instruction < Position then
            Result := @ + (6 - Steps'Pos (Position)) + Steps'Pos (Instruction);
         else
            Result := @ + (Steps'Pos (Instruction) - Steps'Pos (Position));
         end if;
         Position := Instruction;
      end loop;
      return Result;
   end Distance_Robot_Travels;

   --  ----------------------------------------------------------------------
   --  SECTION part 2
   --  ----------------------------------------------------------------------

   function Max_Distance_Robot_Could_Travel
     (Instructions : Waypoints) return Natural
   is
      Counts                 : array (Steps) of Natural := [others => 0];
      Reordered_Instructions : Waypoints (Instructions'Range);
      Index                  : Positive;
   begin
      for Instruction of Instructions loop
         Counts (Instruction) := @ + 1;
      end loop;
      for Ith in 1 .. Counts (Red) loop
         Reordered_Instructions (Ith) := Red;
      end loop;
      Index := Counts (Red);
      for Color in reverse Orange .. Violet loop
         for Ith in 1 .. Counts (Color) loop
            Reordered_Instructions (Index + Ith) := Color;
         end loop;
         Index := @ + Counts (Color);
      end loop;
      return Distance_Robot_Travels (Reordered_Instructions);
   end Max_Distance_Robot_Could_Travel;

begin
   IO.Put_Line
     ("Example distance:"
      & Natural'Image (Distance_Robot_Travels (Example_1)));
   IO.Put_Line
     ("Puzzle distance:"
      & Natural'Image (Distance_Robot_Travels (Instructions)));
   IO.Put_Line
     ("Example_2_1 distance:"
      & Natural'Image (Max_Distance_Robot_Could_Travel (Example_2_1)));
   IO.Put_Line
     ("Example_2_1 distance:"
      & Natural'Image (Max_Distance_Robot_Could_Travel (Example_2_2)));
   IO.Put_Line
     ("Example_2_1 distance:"
      & Natural'Image (Max_Distance_Robot_Could_Travel (Example_2_3)));
   IO.Put_Line
     ("Example_2_1 distance:"
      & Natural'Image (Max_Distance_Robot_Could_Travel (Example_2_4)));
   IO.Put_Line
     ("Puzzle longer distance:"
      & Natural'Image (Max_Distance_Robot_Could_Travel (Instructions)));
end Day02;
