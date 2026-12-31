--  2026 Advent of Code in Ada, day 08: Word Pass

pragma Ada_2022;

with Ada.Numerics.Generic_Elementary_Functions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

procedure Day08 is

   package IO renames Ada.Text_IO;
   package Pos_IO is new IO.Integer_IO (Num => Positive);

   --  ----------------------------------------------------------------------
   --  SECTION essential constants and types
   --  ----------------------------------------------------------------------

   subtype Unbounded_String is Ada.Strings.Unbounded.Unbounded_String;
   use all type Ada.Strings.Unbounded.Unbounded_String;

   type Parameters (Seed_Length : Positive) is record
      Seed          : String (1 .. Seed_Length);
      Start, Length : Positive;
   end record;

   Example : constant Parameters := (5, "abcde", 60, 8);

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   function Read_Input return Parameters is
      Input : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      declare
         Seed_Line     : constant String := IO.Get_Line (Input);
         Start_Line    : constant String := IO.Get_Line (Input);
         Length_Line   : constant String := IO.Get_Line (Input);
         Start, Length : Positive;
         Dummy         : Positive;
      begin
         IO.Close (Input);
         Pos_IO.Get (Start_Line (17 .. Start_Line'Last), Start, Dummy);
         Pos_IO.Get (Length_Line (18 .. Length_Line'Last), Length, Dummy);
         return
           Parameters'
             (Seed_Length => Seed_Line'Last - 7 + 1,
              Seed        => Seed_Line (7 .. Seed_Line'Last),
              Start       => Start,
              Length      => Length);
      end;
   end Read_Input;

   Generator : constant Parameters := Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION part 1: the simple version with input as given
   --  ----------------------------------------------------------------------

   function Reversed (Value : String) return String is
      Result : String (Value'Range);
   begin
      for Ith in reverse 1 .. Value'Length loop
         Result (Value'First + Ith - 1) := Value (Value'Last - Ith + 1);
      end loop;
      return Result;
   end Reversed;

   function Part_1 (Generator : Parameters) return String is
      Value     : Unbounded_String := To_Unbounded_String (Generator.Seed);
      Iteration : Positive := 1;
   begin
      while Length (Value) <= Generator.Start + Generator.Length loop
         Value := @ & Reversed (Slice (Value, Iteration, 2 * Iteration - 1));
         Iteration := @ + 1;
      end loop;
      return
        Slice (Value, Generator.Start, Generator.Start + Generator.Length - 1);
   end Part_1;

   --  ----------------------------------------------------------------------
   --  SECTION part 2: add a ludicrously large number to the password start
   --  ----------------------------------------------------------------------

   type Big_Number is range 0 .. 2 ** 64 - 1;

   function Reverse_Engineer
     (Position, Seed_Length : Big_Number) return Positive
   is
      package Math is new
        Ada.Numerics.Generic_Elementary_Functions (Float_Type => Long_Float);
      Level             : Big_Number :=
        Big_Number
          (Long_Float'Ceiling
             ((-1.0
               + Math.Sqrt
                   (1.0
                    + 8.0
                      * (Long_Float (Position) - Long_Float (Seed_Length))))
              / 2.0));
      Position_In_Level : Big_Number :=
        (Seed_Length + Level * (Level + 1) / 2) - Position;
      Relative_Position : Big_Number;
   begin
      while Position_In_Level >= Level loop
         IO.Put_Line ("Stepping level down");
         Level := @ - 1;
         Position_In_Level :=
           (Seed_Length + Level * (Level + 1) / 2) - Position;
      end loop;
      Relative_Position := Level + Position_In_Level;
      return
        (if Relative_Position <= Seed_Length
         then Positive (Relative_Position)
         else Reverse_Engineer (Relative_Position, Seed_Length));
   end Reverse_Engineer;

   function Part_2 (Generator : Parameters) return String is
      Result : String (1 .. Generator.Length) := [others => '.'];
      Start  : constant Big_Number :=
        100_000_000_000_000 + Big_Number (Generator.Start);
   begin
      for Ith in 1 .. Generator.Length loop
         declare
            Index : constant Positive :=
              Reverse_Engineer
                (Start + Big_Number (Ith) - 1, Generator.Seed'Length);
         begin
            Result (Ith) := Generator.Seed (Index);
         end;
      end loop;
      return Result;
   end Part_2;

begin
   IO.Put_Line ("Example password: " & Part_1 (Example));
   IO.Put_Line ("Actual password: " & Part_1 (Generator));
   IO.Put_Line
     ("No, the example password is actually: " & Part_2 (Example)'Image);
   IO.Put_Line
     ("...and the actual password is actually: " & Part_2 (Generator)'Image);
end Day08;
