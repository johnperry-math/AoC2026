--  2026 Advent of Code in Ada, day 01: Dusty Shed

pragma Ada_2022;

with Ada.Containers.Ordered_Maps;
with Ada.Containers.Vectors;
with Ada.Text_IO;

procedure Day01 is

   package IO renames Ada.Text_IO;
   package Positive_IO is new IO.Integer_IO (Num => Positive);

   --  ----------------------------------------------------------------------
   --  SECTION essential types
   --  ----------------------------------------------------------------------

   package Positive_Lists is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Positive);
   subtype Positive_List is Positive_Lists.Vector;

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   function Read_Input return Positive_List is
      Result : Positive_List;
      Input  : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      while not IO.End_Of_File (Input) loop
         declare
            Line            : String := IO.Get_Line (Input);
            Value, Position : Positive;
         begin
            Positive_IO.Get (Line, Value, Position);
            Result.Append (Value);
         end;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   IDs : Positive_List := Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION Parts 1 and 2
   --  ----------------------------------------------------------------------

   type Frequency_Products is record
      Least, Most : Natural := 1;
   end record;

   function Parts_1_And_2
     (IDs : Positive_List; Number : Positive := 3) return Frequency_Products
   is
      package Positive_To_Positive_Maps is new
        Ada.Containers.Ordered_Maps
          (Key_Type     => Positive,
           Element_Type => Positive);
      subtype Positive_To_Positive_Map is Positive_To_Positive_Maps.Map;
      ID_Counts      : Positive_To_Positive_Map;
      type ID_And_Count is record
         ID    : Positive;
         Count : Positive;
      end record;
      Most_Frequent  : array (1 .. Number) of ID_And_Count :=
        [others => (1, 1)];
      Least_Frequent : array (1 .. Number) of ID_And_Count :=
        [others => (1, Natural'Last)];
      Result         : Frequency_Products;
   begin
      for ID of IDs loop
         if ID_Counts.Contains (ID) then
            ID_Counts.Replace (ID, ID_Counts (ID) + 1);
         else
            ID_Counts.Insert (ID, 1);
         end if;
      end loop;
      for Cursor in ID_Counts.Iterate loop
         declare
            ID    : Positive := Positive_To_Positive_Maps.Key (Cursor);
            Count : Positive := Positive_To_Positive_Maps.Element (Cursor);
         begin
            Insert_If_More_Frequent : for Ith in Most_Frequent'Range loop
               if Count > Most_Frequent (Ith).Count then
                  for Jth in reverse Ith + 1 .. Most_Frequent'Last loop
                     Most_Frequent (Jth) := Most_Frequent (Jth - 1);
                  end loop;
                  Most_Frequent (Ith) := (ID, Count);
                  exit Insert_If_More_Frequent;
               end if;
            end loop Insert_If_More_Frequent;
            Insert_If_Less_Frequent : for Ith in Most_Frequent'Range loop
               if Count < Least_Frequent (Ith).Count then
                  for Jth in reverse Ith + 1 .. Least_Frequent'Last loop
                     Least_Frequent (Jth) := Least_Frequent (Jth - 1);
                  end loop;
                  Least_Frequent (Ith) := (ID, Count);
                  exit Insert_If_Less_Frequent;
               end if;
            end loop Insert_If_Less_Frequent;
         end;
      end loop;
      for Value of Most_Frequent loop
         IO.Put_Line (Value.ID'Image & Value.Count'Image);
         Result.Most := @ * Value.ID;
      end loop;
      for Value of Least_Frequent loop
         IO.Put_Line (Value.ID'Image & Value.Count'Image);
         Result.Least := @ * Value.ID;
      end loop;
      return Result;
   end Parts_1_And_2;
   --  determines the products of both the most and the least frequent values
   --  of IDs; use Number to change the number of values used to determine
   --  the product

   Solutions : constant Frequency_Products := Parts_1_And_2 (IDs);

begin
   IO.Put_Line
     ("The product of the three most common IDs is" & Solutions.Most'Image);
   --  7762392 not right
   IO.Put_Line
     ("The product of the three least common IDs is" & Solutions.Least'Image);
end Day01;
