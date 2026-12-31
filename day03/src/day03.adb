--  2026 Advent of Code in Ada, day 02: Fulminating Farmland

pragma Ada_2022;

with Ada.Containers.Generic_Constrained_Array_Sort;
with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Text_IO;

procedure Day03 is

   package IO renames Ada.Text_IO;

   --  ----------------------------------------------------------------------
   --  SECTION essential constants and types
   --  ----------------------------------------------------------------------

   Dimension : constant Positive := 141;

   type Forest is array (Positive range <>, Positive range <>) of Boolean;

   Has_Tree : Forest (1 .. Dimension, 1 .. Dimension) :=
     [others => [others => False]];

   Example_With_30 : constant Forest (1 .. 5, 1 .. 5) :=
     [others => [others => True]];

   Example_With_196 : constant Forest (1 .. 7, 1 .. 7) :=
     [others => [others => True]];

   Example_2_1 : constant Forest (1 .. 5, 1 .. 5) :=
     [1      => [1 | 5 => True, others => False],
      5      => [1 | 5 => True, others => False],
      others => [others => False]];

   Example_2_2 : constant Forest (1 .. 5, 1 .. 5) :=
     [1 => [2 => True, others => False],
      2 => [5 => True, others => False],
      3 => [others => False],
      4 => [1 => True, others => False],
      5 => [4 => True, others => False]];

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   procedure Read_Input is
      Input : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      for Row in 1 .. Dimension loop
         declare
            Line : constant String := IO.Get_Line (Input);
         begin
            for Col in 1 .. Dimension loop
               if Line (Col) = '#' then
                  Has_Tree (Row, Col) := True;
               end if;
            end loop;
         end;
      end loop;
      IO.Close (Input);
   end Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION Part 1
   --  ----------------------------------------------------------------------

   function Count_Square_Arrangements (Has_Tree : Forest) return Natural is
      Result    : Natural := 0;
      Dimension : constant Positive := Has_Tree'Length (1);
   begin
      --  dumb, brute-force check
      for Size in 1 .. Dimension loop
         for Row in 1 .. Dimension - Size loop
            for Col in 1 .. Dimension - Size loop
               if Has_Tree (Row, Col)
                 and then Has_Tree (Row + Size, Col)
                 and then Has_Tree (Row, Col + Size)
                 and then Has_Tree (Row + Size, Col + Size)
               then
                  Result := @ + 1;
               end if;
            end loop;
         end loop;
      end loop;
      return Result;
   end Count_Square_Arrangements;

   --  ----------------------------------------------------------------------
   --  SECTION Part 2
   --  ----------------------------------------------------------------------

   function Valid_Coords (X, Y : Integer; Dimension : Positive) return Boolean
   is (X in 1 .. Dimension and then Y in 1 .. Dimension);
   --  True iff X and Y are both valid coordinates (i.e., in 1..Dimension)

   --  ----------------------------------------------------------------------
   --  SUBSECTION points
   --  ----------------------------------------------------------------------

   type Point is record
      X, Y : Positive;
   end record;

   function "<" (Left, Right : Point) return Boolean
   is (Left.X < Right.X or else (Left.X = Right.X and then Left.Y < Right.Y));

   function ">" (Left, Right : Point) return Boolean
   is (Left.X > Right.X or else (Left.X = Right.X and then Left.Y > Right.Y));

   --  ----------------------------------------------------------------------
   --  SUBSECTION squares
   --  ----------------------------------------------------------------------

   subtype Count_To_4 is Positive range 1 .. 4;
   type Square is array (Count_To_4) of Point;

   function New_Square
     (X1, X2, X3, X4, Y1, Y2, Y3, Y4 : Positive) return Square
   is
      Result : Square := [(X1, Y1), (X2, Y2), (X3, Y3), (X4, Y4)];
      procedure Sort is new
        Ada.Containers.Generic_Constrained_Array_Sort
          (Index_Type   => Count_To_4,
           Element_Type => Point,
           Array_Type   => Square);
   begin
      Sort (Result);
      return Result;
   end New_Square;
   --  sorts the points to have a canonical order

   function "<" (Left, Right : Square) return Boolean is
   begin
      for Ith in Left'Range loop
         if Left (Ith) < Right (Ith) then
            return True;
         elsif Left (Ith) > Right (Ith) then
            return False;
         end if;
      end loop;
      return False;
   end "<";

   package Square_Sets is new
     Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Square);
   subtype Square_Set is Square_Sets.Set;

   --  ----------------------------------------------------------------------
   --  SUBSECTION counting the rotated squares
   --  ----------------------------------------------------------------------

   function Count_Rotated_Squares (Has_Tree : Forest) return Natural is
      Result                 : Natural := 0;
      Dimension              : constant Positive := Has_Tree'Length (1);
      X1, Y1                 : Positive;
      X2, Y2, X3, Y3, X4, Y4 : Integer;
      Col_Offset             : Integer;
      Already_Counted        : Square_Set;
      New_Square             : Square;
   begin
      for Row in 1 .. Dimension loop
         Y1 := Row;
         for Col in 1 .. Dimension loop
            X1 := Col;
            if not Has_Tree (Y1, X1) then
               goto Continue;
            end if;
            --  kind of a dumb, brute-force approach... but it works:
            --  check all possible offsets that keep the other point in the dimension
            for Row_Offset in 0 .. Dimension - Row loop
               for Col_Offset in
                 0 .. Dimension - Col
                 when Row_Offset + Col_Offset > 0
               loop
                  Y2 := Y1 + Row_Offset;
                  X2 := X1 + Col_Offset;
                  Y3 := Y2 + Col_Offset;
                  X3 := X2 - Row_Offset;
                  Y4 := Y1 + Col_Offset;
                  X4 := X1 - Row_Offset;
                  if Valid_Coords (X2, Y2, Dimension)
                    and then Valid_Coords (X3, Y3, Dimension)
                    and then Valid_Coords (X4, Y4, Dimension)
                    and then Has_Tree (Y1, X1)
                    and then Has_Tree (Y2, X2)
                    and then Has_Tree (Y3, X3)
                    and then Has_Tree (Y4, X4)
                  then
                     New_Square := New_Square (X1, X2, X3, X4, Y1, Y2, Y3, Y4);
                     if not Already_Counted.Contains (New_Square) then
                        Result := @ + 1;
                        Already_Counted.Insert (New_Square);
                     end if;
                  end if;
               end loop;
            end loop;
            <<Continue>>
         end loop;
      end loop;
      return Result;
   end Count_Rotated_Squares;

begin
   IO.Put_Line
     ("Should be 30:" & Count_Square_Arrangements (Example_With_30)'Image);
   IO.Put_Line
     ("Should be 196:" & Count_Rotated_Squares (Example_With_196)'Image);
   IO.Put_Line ("2.1:" & Count_Rotated_Squares (Example_2_1)'Image);
   IO.Put_Line ("2.2:" & Count_Rotated_Squares (Example_2_2)'Image);

   Read_Input;
   IO.Put_Line ("Squares:" & Count_Square_Arrangements (Has_Tree)'Image);
   IO.Put_Line ("Rotated squares:" & Count_Rotated_Squares (Has_Tree)'Image);
end Day03;
