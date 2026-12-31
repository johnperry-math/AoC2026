--  2026 Advent of Code in Ada, day 04: perilous pier

pragma Ada_2022;

with Ada.Containers;
with Ada.Containers.Indefinite_Vectors;
with Ada.Text_IO;

procedure Day04 is

   package IO renames Ada.Text_IO;

   --  ----------------------------------------------------------------------
   --  SECTION essential types and constants
   --  ----------------------------------------------------------------------

   package String_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => String);
   subtype String_List is String_Lists.Vector;

   --  ----------------------------------------------------------------------
   --  SUBSECTION constants for testing
   --  ----------------------------------------------------------------------

   Separated : constant String_List :=
     ["rro??",
      "?g",
      "?g???",
      "??r?????",
      "??g?",
      "??",
      "yy?v?o",
      "???v",
      "b?g??",
      "?y??v?or",
      "????r?o",
      "??",
      "?????",
      "?r??v?r"];

   Concatenated : constant String :=
     "rro???g?g?????r???????g???yy?v?o???vb?"
     & "g???y??v?or????r?o????????r??v?r";

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

   function Read_Input return String_List is
      Result : String_List;
      Input  : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      while not IO.End_Of_File (Input) loop
         Result.Append (IO.Get_Line (Input));
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   Bar_Codes : constant String_List := Read_Input;

   --  ----------------------------------------------------------------------
   --  SECTION part 1
   --  ----------------------------------------------------------------------

   function Determine_Minimum (Word : String) return Positive is
      Assignment : Character;
      Might_Work : Boolean;
      Position   : Positive;
   begin
      for Sub_Length in 1 .. Word'Length - 1 loop
         Might_Work := True;
         Checking_Length : for Index in 1 .. Sub_Length loop
            Assignment := '?';
            for Period in 0 .. (Word'Length / Sub_Length) + 1 loop
               Position := Period * Sub_Length + Index;
               if Position <= Word'Length then
                  if Word (Position) /= '?' then
                     if Assignment = '?' then
                        Assignment := Word (Position);
                     elsif Assignment /= Word (Position) then
                        Might_Work := False;
                        exit Checking_Length;
                     end if;
                  end if;
               end if;
            end loop;
         end loop Checking_Length;
         if Might_Work then
            return Sub_Length;
         end if;
      end loop;
      return Word'Length;
   end Determine_Minimum;
   --  determines the minimum instructions needed to print Word.
   --  accomplishes this by sliding a window of increasing lengths
   --  across Word and seeing whether it will assign
   --  one and only one character to each item of the window

   function Total_Required_Instructions (Codes : String_List) return Natural is
      Result : Natural := 0;
   begin
      for Code of Codes loop
         Result := @ + Determine_Minimum (Code);
      end loop;
      return Result;
   end Total_Required_Instructions;
   --  determines the minimum number of required instructions
   --  to print all codes

   --  ----------------------------------------------------------------------
   --  SECTION part 2
   --  ----------------------------------------------------------------------

   function Concat (Codes : String_List) return String is
      Length : Natural := 0;
   begin
      for Code of Codes loop
         Length := @ + Code'Length;
      end loop;
      declare
         Single_String : String (1 .. Length);
         Position      : Positive := 1;
      begin
         for Code of Codes loop
            Single_String (Position .. Position + Code'Length - 1) := Code;
            Position := @ + Code'Length;
         end loop;
         return Single_String;
      end;
   end Concat;
   --  concatenates Codes into one String

begin
   IO.Put_Line ("Should be 3:" & Determine_Minimum ("rgbrgbrgbr")'Image);
   IO.Put_Line ("Should be 2:" & Determine_Minimum ("?rv")'Image);
   IO.Put_Line ("Should be 5:" & Determine_Minimum ("o??v???y")'Image);
   IO.Put_Line ("Should be 4:" & Determine_Minimum ("??bg?v??")'Image);
   IO.Put_Line ("Should be 1:" & Determine_Minimum ("??b?????")'Image);
   IO.Put_Line ("Should be 1:" & Determine_Minimum ("???")'Image);

   IO.Put_Line
     ("Total required instructions for part 1:"
      & Total_Required_Instructions (Bar_Codes)'Image);

   IO.Put_Line ("Should be 16:" & Determine_Minimum (Concatenated)'Image);

   IO.Put_Line ("String 1:" & Concat (Separated));
   IO.Put_Line ("String 2:" & Concatenated);

   IO.Put_Line
     ("Total required instructions for part 2:"
      & Determine_Minimum (Concat (Bar_Codes))'Image);
end Day04;
