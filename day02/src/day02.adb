pragma Ada_2022;

with Ada.Text_IO;

procedure Day02 is

   package IO renames Ada.Text_IO;

   type Steps is (Red, Orange, Yellow, Green, Blue, Violet);

   type Waypoints is array (Positive range <>) of Steps;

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
   Example_1    : constant Waypoints := [Orange, Blue, Blue, Violet, Blue];

   function Part_1 (Instructions : Waypoints) return Natural is
      Result   : Natural := 0;
      Position : Steps := Red;
   begin
      for Instruction of Instructions loop
         declare
            Curr_Pos  : constant Natural := Steps'Pos (Position);
            Instr_Pos : constant Natural := Steps'Pos (Instruction);
         begin
            if Instr_Pos = Curr_Pos then
               Result := @ + 6;
            elsif Instr_Pos < Curr_Pos then
               Result := @ + (6 - Curr_Pos) + Instr_Pos;
            else
               Result := @ + (Instr_Pos - Curr_Pos);
            end if;
            Position := Instruction;
         end;
      end loop;
      return Result;
   end Part_1;

   function Part_2 (Instructions : Waypoints) return Natural is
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
      return Part_1 (Reordered_Instructions);
   end Part_2;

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

begin
   IO.Put_Line ("Example distance:" & Natural'Image (Part_1 (Example_1)));
   IO.Put_Line ("Puzzle distance:" & Natural'Image (Part_1 (Instructions)));
   IO.Put_Line
     ("Example_2_1 distance:" & Natural'Image (Part_2 (Example_2_1)));
   IO.Put_Line
     ("Example_2_1 distance:" & Natural'Image (Part_2 (Example_2_2)));
   IO.Put_Line
     ("Example_2_1 distance:" & Natural'Image (Part_2 (Example_2_3)));
   IO.Put_Line
     ("Example_2_1 distance:" & Natural'Image (Part_2 (Example_2_4)));
   IO.Put_Line
     ("Puzzle longer distance:" & Natural'Image (Part_2 (Instructions)));
end Day02;
