--  2026 Advent of Code in Ada, day 10: icy expanse

pragma Ada_2022;

with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Hashed_Sets;
with Ada.Containers.Indefinite_Ordered_Maps;
with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

procedure Day07 is

   package IO renames Ada.Text_IO;
   package Int_IO is new IO.Integer_IO (Num => Integer);

   package UBS renames Ada.Strings.Unbounded;
   subtype UBString is UBS.Unbounded_String;

   --  ----------------------------------------------------------------------
   --  SECTION general types, variables, and constants
   --  ----------------------------------------------------------------------

   Debugging : constant Boolean := False;
   --  set to True for a little more output

   package String_Sets is new
     Ada.Containers.Indefinite_Hashed_Sets
       (Element_Type        => String,
        Hash                => Ada.Strings.Hash,
        Equivalent_Elements => "=");
   subtype String_Set is String_Sets.Set;

   --  ----------------------------------------------------------------------
   --  SUBSECTION instructions and their supporting types
   --  ----------------------------------------------------------------------

   --  ----------------------------------------------------------------------
   --  SUBSECTION supporting types: Description, Coordinate
   --  ----------------------------------------------------------------------

   type Description is (Known, Offset, Between, Edge, Equal);
   --  relationships between locations
   --  @enum Known the location's precise location is known
   --  @enum Offset the location is offset from another location
   --  @enum Between the location is between two other locations
   --  @enum Edge the location is at the edge of the line segment
   --        specified by two other locations
   --        (this does not appear in the original input, but is
   --         at least useful and probably necessary to add)
   --  @enum Equal the location is equal to another location
   --        (this does not appear in the original input, but is
   --         at least useful to add)

   type Coordinate is record
      X, Y : Integer;
   end record;

   function "<" (Left, Right : Coordinate) return Boolean
   is (Left.X < Right.X or else (Left.X = Right.X and then Left.Y < Right.Y));

   --  ----------------------------------------------------------------------
   --  SUBSECTION the Instruction type
   --  ----------------------------------------------------------------------

   type Instruction (Kind : Description := Known) is record
      case Kind is
         when Known =>
            Location : Coordinate;
            --  when the location is Known, indicates
            --  the precise coordinate

         when Offset =>
            Relative_To : UBString;
            --  when the location is Offset, indicates
            --  the location this location is offset frmo
            Dx, Dy      : Integer;
            --  when the location is Offset, indicates
            --  the x- and y-offsets from Relative_To to this location

         when Between =>
            First, Second : UBString;
            --  when the location is Between, indicates
            --  the two locations it's between

         when Edge =>
            Midpoint, Opposite : UBString;
            --  when the location is Edge, indicates
            --  the two locations that lie on the line segment of which
            --  this location is an edge; Opposite is the other

         when Equal =>
            Equivalents : String_Set;
            --  when the location is Equal, indicates locations
            --  locations that this is inferred equal to

      end case;
   end record;

   --  ----------------------------------------------------------------------
   --  SUBSECTION constructors
   --  ----------------------------------------------------------------------

   function New_Known (X, Y : Integer) return Instruction
   is (Known, Coordinate'(X, Y));
   --  returns a new instruction stating that a location is at X, Y

   function New_Offset
     (Relative_To : String; Dx, Dy : Integer) return Instruction
   is (Offset, UBS.To_Unbounded_String (Relative_To), Dx, Dy);
   --  returns a new instruction stating that a location is
   --  offset Dx, Dy from Relative_To

   function New_Between (First, Second : String) return Instruction
   is (Between,
       UBS.To_Unbounded_String (if First < Second then First else Second),
       UBS.To_Unbounded_String (if First < Second then Second else First))
   with
     Post =>
       UBS.To_String (New_Between'Result.First)
       < UBS.To_String (New_Between'Result.Second);
   --  returns a new instruction stating that a location is
   --  between First and Second; no ordering is inferred about left, right,
   --  etc; construction guarantees that Second is lexicographically larger
   --  than First

   function New_Edge (Midpoint, Opposite : String) return Instruction
   is (Edge,
       UBS.To_Unbounded_String (Midpoint),
       UBS.To_Unbounded_String (Opposite));
   --  returns a new instruction stating that a location is
   --  at the edge of the segment whose other locations are the Opposite edge
   --  and whose midpoint is given

   --  ----------------------------------------------------------------------
   --  SUBSECTION properties
   --  ----------------------------------------------------------------------

   function Same_Offset_Delta (Left, Right : Instruction) return Boolean
   is (Left.Dx = Right.Dx and then Left.Dy = Right.Dy)
   with Pre => Left.Kind = Offset and then Right.Kind = Offset;
   --  true if and only if Left and Right are Offset instructions
   --  (THIS IS NOT CHECKED; IT IS INCUMBENT ON YOU TO VERIFY THIS)
   --  and their respective offsets are equal

   function "<" (Left, Right : String_Set) return Boolean is
      Left_Cursor  : String_Sets.Cursor := Left.Iterate.First;
      Right_Cursor : String_Sets.Cursor := Right.Iterate.First;
      use all type String_Sets.Cursor;
   begin
      while Left_Cursor /= String_Sets.No_Element
        and then Right_Cursor /= String_Sets.No_Element
      loop
         if Element (Left_Cursor) < Element (Right_Cursor) then
            return True;
         elsif Element (Left_Cursor) > Element (Right_Cursor) then
            return False;
         end if;
         Left.Next (Left_Cursor);
         Right.Next (Right_Cursor);
      end loop;
      if Left_Cursor = String_Sets.No_Element
        and then Right_Cursor = String_Sets.No_Element
      then
         --  equal
         return False;
      elsif Left_Cursor = String_Sets.No_Element then
         --  left shorter, otherwise equal
         return True;
      else
         --  right shorter, otherwise equal
         return False;
      end if;
   end "<";
   --  True according to the following heuristics:
   --  * Left is a proper subset of Right
   --  * Left is not a proper subset, and its first proper element is smaller
   --    than Right's first element appearing after the last one found in Left

   function "<" (Left, Right : Instruction) return Boolean
   is (Left.Kind < Right.Kind
       or else
         (Left.Kind = Right.Kind
          and then
            (case Left.Kind is
               when Known   => Left.Location < Right.Location,
               when Between =>
                 UBS.To_String (Left.First) < UBS.To_String (Right.First)
                 or else
                   (UBS.To_String (Left.First) = UBS.To_String (Right.First)
                    and then
                      UBS.To_String (Left.Second)
                      < UBS.To_String (Right.Second)),
               when Offset  =>
                 UBS.To_String (Left.Relative_To)
                 < UBS.To_String (Right.Relative_To)
                 or else
                   (UBS.To_String (Left.Relative_To)
                    = UBS.To_String (Right.Relative_To)
                    and then
                      (Left.Dx < Right.Dx
                       or else
                         (Left.Dx = Right.Dx and then Left.Dy < Right.Dy))),
               when Edge    =>
                 UBS.To_String (Left.Midpoint) < UBS.To_String (Right.Midpoint)
                 or else
                   (UBS.To_String (Left.Midpoint)
                    = UBS.To_String (Right.Midpoint)
                    and then
                      UBS.To_String (Left.Opposite)
                      < UBS.To_String (Right.Opposite)),
               when Equal   => Left.Equivalents < Right.Equivalents)));
   --  determined by the topmost of these criteria that applies:
   --  * Left's Kind is smaller than Right's
   --  * Left's Kind equals Right's, and
   --    * when Known, Left's Location is smaller than Right's
   --    * when Between, Left's First is smaller than Right's, or
   --      they are equal and left's Second is smaller than Right's
   --    * when Offset, Left's Relative_To is smaller than Right's, or
   --      they are equal and Left's Dx is smaller than Right's, or
   --      Relative_To and Dx are both equal, and
   --      Left's Dy is smaller than Right's
   --    * when Edge, Left's Midponit is smaller than Right's, or
   --      they are equal and Left's Opposite is smaller than Right's
   --    * when Equal, Left's Equivalents are smaller than Right's

   procedure Put_Image (Self : Instruction) is
   begin
      case Self.Kind is
         when Known   =>
            IO.Put ("at" & Self.Location.X'Image & Self.Location.Y'Image);

         when Offset  =>
            IO.Put
              ("offset"
               & Self.Dx'Image
               & Self.Dy'Image
               & " from "
               & UBS.To_String (Self.Relative_To));

         when Between =>
            IO.Put
              ("between "
               & UBS.To_String (Self.First)
               & " and "
               & UBS.To_String (Self.Second));

         when Edge    =>
            IO.Put
              ("edge of "
               & UBS.To_String (Self.Midpoint)
               & " and "
               & UBS.To_String (Self.Opposite));

         when Equal   =>
            IO.Put ("Equal to ");
            for Each of Self.Equivalents loop
               IO.Put (Each);
            end loop;

      end case;
   end Put_Image;

   --  ----------------------------------------------------------------------
   --  SUBSECTION sets of instructions and mappings of locations to
   --             multiple instructions of the same
   --  ----------------------------------------------------------------------

   package Instruction_Sets is new
     Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Instruction);
   subtype Instruction_Set is Instruction_Sets.Set;

   package String_To_Instruction_Maps is new
     Ada.Containers.Indefinite_Ordered_Maps
       (Key_Type     => String,
        Element_Type => Instruction_Set,
        "="          => Instruction_Sets."=");
   subtype String_To_Instruction_Map is String_To_Instruction_Maps.Map;

   --  ----------------------------------------------------------------------
   --  I/O general types, variables, and constants
   --  ----------------------------------------------------------------------

   Invalid_Instruction : exception;
   --  raised when an invalid instruction is found in the input -- so,
   --  basically not raised unless Read_Input is mis-programmed

   procedure Add
     (Location        : String;
      New_Instruction : Instruction;
      Map             : in out String_To_Instruction_Map) is
   begin
      if Map.Contains (Location) then
         Map (Location).Include (New_Instruction);
      else
         Map.Insert (Location, [New_Instruction]);
      end if;
   end Add;
   --  adds New_Instruction to the set of rewrite instructions for Location

   function Read_Input return String_To_Instruction_Map is
      Result : String_To_Instruction_Map;
      Input  : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, "input.txt");
      while not IO.End_Of_File (Input) loop
         declare
            Line            : constant String := IO.Get_Line (Input);
            Position        : Positive := Ada.Strings.Fixed.Index (Line, " ");
            Location        : constant String := Line (1 .. Position - 1);
            New_Instruction : Instruction;
         begin
            --  the case statement lets us process this VMS-style
            case Line (Position + 4) is
               when '-' | '+' =>
                  declare
                     Dx, Dy : Integer;
                  begin
                     Int_IO.Get
                       (Line (Position + 4 .. Line'Last), Dx, Position);
                     Int_IO.Get
                       (Line (Position + 2 .. Line'Last), Dy, Position);
                     New_Instruction :=
                       New_Offset (Line (Position + 7 .. Line'Last), Dx, Dy);
                  end;

               when 'b'       =>
                  declare
                     End_Of_First : constant Positive :=
                       Ada.Strings.Fixed.Index
                         (Line (Position + 12 .. Line'Last), " ");
                     First        : constant String :=
                       Line (Position + 12 .. End_Of_First - 1);
                     Second       : constant String :=
                       Line (End_Of_First + 5 .. Line'Last);
                  begin
                     New_Instruction := New_Between (First, Second);
                  end;

               when 'a'       =>
                  declare
                     X, Y : Integer;
                  begin
                     Int_IO.Get
                       (Line (Position + 7 .. Line'Last), X, Position);
                     Int_IO.Get
                       (Line (Position + 2 .. Line'Last), Y, Position);
                     New_Instruction := New_Known (X, Y);
                  end;

               when others    =>
                  raise Invalid_Instruction with Line;
            end case;
            Add (Location, New_Instruction, Result);
            case New_Instruction.Kind is
               when Edge | Equal | Known =>
                  --  these either don't exist yet or don't need
                  --  a corresponding inverse
                  null;

               when Offset               =>
                  Add
                    (UBS.To_String (New_Instruction.Relative_To),
                     New_Offset
                       (Location, -New_Instruction.Dx, -New_Instruction.Dy),
                     Result);

               when Between              =>
                  Add
                    (UBS.To_String (New_Instruction.First),
                     New_Edge
                       (Location, UBS.To_String (New_Instruction.Second)),
                     Result);
                  Add
                    (UBS.To_String (New_Instruction.Second),
                     New_Edge
                       (Location, UBS.To_String (New_Instruction.First)),
                     Result);

            end case;
         end;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   procedure Put_Definitions (Definitions : String_To_Instruction_Map) is
   begin
      IO.Put_Line ("::::");
      IO.Put_Line ("Definitions are now:");
      for Cursor in Definitions.Iterate loop
         IO.Put ("   " & String_To_Instruction_Maps.Key (Cursor) & ": ");
         for Definition of String_To_Instruction_Maps.Element (Cursor) loop
            Put_Image (Definition);
            IO.Put (" ");
         end loop;
         IO.New_Line;
      end loop;
      IO.Put_Line ("----");
   end Put_Definitions;
   --  useful for debugging

   Definitions : constant String_To_Instruction_Map := Read_Input;
   --  the definitions given in the input

   --  ----------------------------------------------------------------------
   --  SECTION types and routines used to determine an exact location
   --  ----------------------------------------------------------------------

   --  ----------------------------------------------------------------------
   --  SUBSECTION supporting type
   --  ----------------------------------------------------------------------

   type Maybe_Known (Has_Value : Boolean := False) is record
      case Has_Value is
         when True =>
            Location : Coordinate;

         when False =>
            null;
      end case;
   end record;
   --  a result that may be known, in which case Location has a value...
   --  but then again, it may not be, which case Location won't exist, so
   --  don't try to access it

   function New_Location (X, Y : Integer) return Maybe_Known
   is (True, Coordinate'(X, Y));
   --  returns a definitely known location at X, Y

   --  ----------------------------------------------------------------------
   --  SUBSECTION recursive functions
   --  ----------------------------------------------------------------------

   function Locate
     (Name           : String;
      Dictionary     : String_To_Instruction_Map;
      Passed_Through : String_Set;
      Inset          : Natural := 0) return Maybe_Known;
   --  looks for Name in Dictionary and tries to recursively find
   --  its exact location, without visiting anything in Passed_Through,
   --  the idea being that Passed_Through contains locations we have already
   --  visited on our way to this point; Inset is used when Debugging and
   --  should be increased by one on every recursive call

   function Locate_Offset
     (Dictionary     : String_To_Instruction_Map;
      Definition     : Instruction;
      Passed_Through : String_Set;
      Inset          : Natural) return Maybe_Known
   with Pre => Definition.Kind = Offset
   is
      Result : Maybe_Known;
   begin
      if Dictionary.Contains (UBS.To_String (Definition.Relative_To))
        and then
          not Passed_Through.Contains (UBS.To_String (Definition.Relative_To))
      then
         declare
            Source : constant Maybe_Known :=
              Locate
                (UBS.To_String (Definition.Relative_To),
                 Dictionary,
                 Passed_Through,
                 Inset + 1);
         begin
            if Source.Has_Value then
               Result :=
                 New_Location
                   (Source.Location.X + Definition.Dx,
                    Source.Location.Y + Definition.Dy);
            end if;
         end;
      end if;
      return Result;
   end Locate_Offset;
   --  attempts to locate a name (not supplied) when Definition indicates
   --  its offset from another location; will recursively call Locate
   --  on Relative_To and if found return the correct location
   --  after the offset

   function Locate_Between
     (Dictionary     : String_To_Instruction_Map;
      Definition     : Instruction;
      Passed_Through : String_Set;
      Inset          : Natural) return Maybe_Known
   with Pre => Definition.Kind = Between
   is
      Result : Maybe_Known;
   begin
      if Dictionary.Contains (UBS.To_String (Definition.First))
        and then Dictionary.Contains (UBS.To_String (Definition.Second))
        and then not Passed_Through.Contains (UBS.To_String (Definition.First))
        and then
          not Passed_Through.Contains (UBS.To_String (Definition.Second))
      then
         declare
            First_Location  : constant Maybe_Known :=
              Locate
                (UBS.To_String (Definition.First),
                 Dictionary,
                 Passed_Through,
                 Inset + 1);
            Second_Location : constant Maybe_Known :=
              Locate
                (UBS.To_String (Definition.Second),
                 Dictionary,
                 Passed_Through,
                 Inset + 1);
         begin
            if First_Location.Has_Value and then Second_Location.Has_Value then
               Result :=
                 Maybe_Known'
                   (Has_Value => True,
                    Location  =>
                      ((First_Location.Location.X + Second_Location.Location.X)
                       / 2,
                       (First_Location.Location.Y + Second_Location.Location.Y)
                       / 2));
            end if;
         end;
      end if;
      return Result;
   end Locate_Between;
   --  attempts to locate a name (not supplied) and when Definition indicates
   --  that it lies bewteen two other locations; recursively calls Locate on
   --  those two locations; if their locations are known or can be inferred,
   --  returns the correct location between them for this one

   function Locate_Equal
     (Dictionary     : String_To_Instruction_Map;
      Definition     : Instruction;
      Passed_Through : String_Set;
      Inset          : Positive) return Maybe_Known
   with Pre => Definition.Kind = Equal
   is
      Result : Maybe_Known;
   begin
      for Other of Definition.Equivalents when not Result.Has_Value loop
         if Dictionary.Contains (Other)
           and then not Passed_Through.Contains (Other)
         then
            declare
               Source : constant Maybe_Known :=
                 Locate (Other, Dictionary, Passed_Through, Inset + 1);
            begin
               if Source.Has_Value then
                  Result := Source;
               end if;
            end;
         end if;
      end loop;
      return Result;
   end Locate_Equal;
   --  attempts to locate a name (not supplied) and when Definition indicates
   --  that it is equal to another, recursively calls Locate on that Other; if
   --  its location is known or can be inferred, returns that location
   --  for this one

   function Locate
     (Name           : String;
      Dictionary     : String_To_Instruction_Map;
      Passed_Through : String_Set;
      Inset          : Natural := 0) return Maybe_Known
   is
      Now_Passed_Through : String_Set := Passed_Through;
      Result             : Maybe_Known;
   begin
      if not Dictionary.Contains (Name) then
         raise Constraint_Error with Name;
      end if;
      declare
         Definitions :
           constant String_To_Instruction_Maps.Constant_Reference_Type :=
             Dictionary.Constant_Reference (Name);
      begin
         Now_Passed_Through.Insert (Name);
         for Definition of Definitions loop
            case Definition.Kind is
               when Known   =>
                  Result :=
                    Maybe_Known'
                      (Has_Value => True, Location => Definition.Location);

               when Offset  =>
                  Result :=
                    Locate_Offset
                      (Dictionary, Definition, Now_Passed_Through, Inset);

               when Between =>
                  Result :=
                    Locate_Between
                      (Dictionary, Definition, Now_Passed_Through, Inset);

               when Edge    =>
                  --  only needed for part 2
                  null;

               when Equal   =>
                  Result :=
                    Locate_Equal
                      (Dictionary, Definition, Now_Passed_Through, Inset);

            end case;

            if Result.Has_Value then
               return Result;
            end if;
         end loop;
      end;
      return Result;
   end Locate;

   --  ----------------------------------------------------------------------
   --  SECTION preprocessing the input to obtain more useful instructions
   --  ----------------------------------------------------------------------

   package String_To_String_Set_Maps is new
     Ada.Containers.Indefinite_Hashed_Maps
       (Key_Type        => String,
        Element_Type    => String_Set,
        Hash            => Ada.Strings.Hash,
        Equivalent_Keys => "=",
        "="             => String_Sets."=");
   subtype String_To_String_Set_Map is String_To_String_Set_Maps.Map;

   procedure Define_Replacement
     (Term, Definition : String;
      Replacements     : in out String_To_String_Set_Map) is
   begin
      if Replacements.Contains (Term) then
         Replacements (Term).Include (Definition);
      else
         Replacements.Insert (Term, [Definition]);
      end if;
      if Replacements.Contains (Definition) then
         Replacements (Definition).Include (Term);
      else
         Replacements.Insert (Definition, [Term]);
      end if;
   end Define_Replacement;
   --  adds or assigns Definition to Term's replacements, and
   --  adds or assigns Term to Definition's replacements

   function Perform_Replacements
     (Definitions  : String_To_Instruction_Map;
      Replacements : String_To_String_Set_Map) return String_To_Instruction_Map
   is
      Result : String_To_Instruction_Map := Definitions;
      use all type String_To_String_Set_Maps.Cursor;
   begin
      for Cursor in Replacements.Iterate loop
         declare
            Term          : constant String := Key (Cursor);
            Values        : constant String_Set := Element (Cursor);
            Term_To_Value : constant Instruction :=
              (Equal, [for Value of Values => Value]);
            Value_To_Term : constant Instruction :=
              (Equal, [for Value of Values => Value]);
         begin
            if Result.Contains (Term) then
               Result (Term).Include (Term_To_Value);
            else
               Result.Include (Term, [Term_To_Value]);
            end if;
            for Value of Values loop
               if Result.Contains (Value) then
                  Result (Term).Include (Value_To_Term);
               else
                  Result.Include (Term, [Value_To_Term]);
               end if;
            end loop;
         end;
      end loop;
      return Result;
   end Perform_Replacements;
   --  returns a copy of Definitions where the defined Replacements
   --  have been added or assigned

   function Cleaned_Offsets
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      Result       : String_To_Instruction_Map := Definitions;
      Replacements : String_To_String_Set_Map;
      use all type UBString;
   begin
      IO.Put_Line
        ("Offsets starting with" & Definitions.Length'Image & " definitions");
      for Definition of Result loop
         for First of Definition when First.Kind = Offset loop
            for Second of
              Definition
              when Second.Kind = Offset
              and then Second.Relative_To /= First.Relative_To
              and then Same_Offset_Delta (First, Second)
            loop
               Define_Replacement
                 (UBS.To_String (First.Relative_To),
                  UBS.To_String (Second.Relative_To),
                  Replacements);
            end loop;
         end loop;
      end loop;
      Result := Perform_Replacements (Result, Replacements);

      IO.Put_Line
        ("Offsets concluding with"
         & Result.Length'Image
         & " definitions with"
         & Replacements.Length'Image
         & " replacements");
      return Result;
   end Cleaned_Offsets;
   --  returns a copy of Definitions where any Y and Z that are offset
   --  the same amount from the same X are deemed equivalent

   function Cleaned_Middles
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      --  if A appears between B and C and A' appears between B and C,
      --  then A must be the same as A', so replace A by A'
      Result       : String_To_Instruction_Map := Definitions;
      use all type UBS.Unbounded_String;
      Replacements : String_To_String_Set_Map;
   begin
      IO.Put_Line
        ("Middles starting with" & Result.Length'Image & " definitions");
      for First_Cursor in Result.Iterate loop
         declare
            First_Key : constant String :=
              String_To_Instruction_Maps.Key (First_Cursor);
            First_Def : constant Instruction_Set := Result.Element (First_Key);
         begin
            for First_Alt of First_Def when First_Alt.Kind = Between loop
               for Second_Cursor in Result.Iterate loop
                  declare
                     Second_Key : constant String :=
                       String_To_Instruction_Maps.Key (Second_Cursor);
                     Second_Def : Instruction_Set;
                  begin
                     if First_Key /= Second_Key then
                        Second_Def := Result.Element (Second_Key);
                        for Second_Alt of
                          Second_Def
                          when Second_Alt.Kind = Between
                        loop
                           if First_Alt.First = Second_Alt.First
                             and then First_Alt.Second = Second_Alt.Second
                           then
                              Define_Replacement
                                (First_Key, Second_Key, Replacements);
                           end if;
                        end loop;
                     end if;
                  end;
               end loop;
            end loop;
         end;
      end loop;
      Result := Perform_Replacements (Result, Replacements);

      IO.Put_Line
        ("Middles completing with"
         & Result.Length'Image
         & " definitions with"
         & Replacements.Length'Image
         & " replacements");
      return Result;
   end Cleaned_Middles;
   --  returns a copy of Definitions where any A and A' that appear between
   --  the same pair B and C are deemed equivalent

   function Cleaned_Edges
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      --  if A appears between B and C and also between B and D;
      --  then C must be the same as D, so replace C by D
      Replacements : String_To_String_Set_Map;
      use all type UBS.Unbounded_String;
      Result       : String_To_Instruction_Map := Definitions;
   begin
      IO.Put_Line
        ("Edges starting with" & Result.Length'Image & " definitions");
      --  continue looping until no more changes are found
      --  First_Key find "accidental" renamings (i.e., C or D)
      for Definition of Result loop
         --  compare each distinct pair of Working_Definitions and
         --  see if they imply a renaming
         for First of Definition when First.Kind = Between loop
            for Second of
              Definition
              when Second.Kind = Between and then Second /= First
            loop
               if First.First = Second.First then
                  Define_Replacement
                    (UBS.To_String (First.Second),
                     UBS.To_String (Second.Second),
                     Replacements);
               elsif First.First = Second.Second then
                  Define_Replacement
                    (UBS.To_String (First.Second),
                     UBS.To_String (Second.First),
                     Replacements);
               elsif First.Second = Second.First then
                  Define_Replacement
                    (UBS.To_String (First.First),
                     UBS.To_String (Second.Second),
                     Replacements);
               elsif First.Second = Second.Second then
                  Define_Replacement
                    (UBS.To_String (First.First),
                     UBS.To_String (Second.First),
                     Replacements);
               end if;
            end loop;
         end loop;
      end loop;
      Result := Perform_Replacements (Result, Replacements);

      IO.Put_Line
        ("Edges reduced to"
         & Result.Length'Image
         & " definitions with"
         & Replacements.Length'Image
         & " replacements");
      return Result;
   end Cleaned_Edges;
   --  returns a copy of Definitions where any C and D that appear
   --  at the edge of a line segment where A is the midpoint and
   --  B the other edge are deemed equivalent

   procedure Add_Any_Parallelograms_For
     (Middle        : String;
      First, Second : Instruction;
      Instructions  : in out String_To_Instruction_Map;
      Additions     : in out Natural)
   is
      use all type UBString;
      use all type String_To_Instruction_Maps.Cursor;
   begin
      for Inner_Cursor in Instructions.Iterate loop
         declare
            Candidate  : constant String := Key (Inner_Cursor);
            Alternates : constant Instruction_Set := Element (Inner_Cursor);
         begin
            --  make sure it's a different point
            if Candidate /= Middle then
               -- look through the possible instructions for Candidate
               for Alternate of Alternates loop
                  --  we only care if Candidate lies between these points
                  if Alternate.Kind = Between
                    and then
                      ((Alternate.First = First.Relative_To
                        and then Alternate.Second = Second.Relative_To)
                       or else
                         (Alternate.First = Second.Relative_To
                          and then Alternate.Second = First.Relative_To))
                  then
                     Instructions (Middle).Include
                       (New_Offset (Candidate, First.Dx, First.Dy));
                     Instructions (Candidate).Include
                       (New_Offset (Middle, -First.Dx, -First.Dy));
                     Additions := @ + 1;
                  end if;
               end loop;
            end if;
         end;
      end loop;
   end Add_Any_Parallelograms_For;
   --  modifies Instructions so that if
   --  * Middle lies between First and Second,
   --  * A is not equal to Middle,
   --  * A lies between B and C,
   --  * B is offset from First, and
   --  * C is offset from Second by the same amount,
   --
   --  then new, correct Offset commands are added to Middle with respect to A
   --  and to A with respect to Middle

   procedure Seek_And_Fix_Parallelograms
     (Term         : String;
      Definition   : Instruction;
      Instructions : in out String_To_Instruction_Map;
      Additions    : in out Natural)
   is
      First          : constant String := UBS.To_String (Definition.First);
      Second         : constant String := UBS.To_String (Definition.Second);
      First_Entries  :
        constant String_To_Instruction_Maps.Constant_Reference_Type :=
          Instructions.Constant_Reference (First);
      Second_Entries :
        constant String_To_Instruction_Maps.Constant_Reference_Type :=
          Instructions.Constant_Reference (Second);
   begin
      Outer : for First_Entry of First_Entries when First_Entry.Kind = Offset
      loop
         for Second_Entry of Second_Entries when Second_Entry.Kind = Offset
         loop
            if Same_Offset_Delta (First_Entry, Second_Entry) then
               Add_Any_Parallelograms_For
                 (Term, First_Entry, Second_Entry, Instructions, Additions);
            end if;
         end loop;
      end loop Outer;
   end Seek_And_Fix_Parallelograms;
   --  use any relevant parallelograms to identify other locations
   --  offset from Term

   function Simplified_Parallelograms
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      Result    : String_To_Instruction_Map := Definitions;
      Additions : Natural := 0;
      use all type UBString;
   begin
      for Cursor in Result.Iterate loop
         declare
            Term    : constant String :=
              String_To_Instruction_Maps.Key (Cursor);
            Entries : constant Instruction_Set :=
              String_To_Instruction_Maps.Element (Cursor);
         begin
            for Definition of Entries when Definition.Kind = Between loop
               if Definitions.Contains (UBS.To_String (Definition.First))
                 and then
                   Definitions.Contains (UBS.To_String (Definition.Second))
               then
                  Seek_And_Fix_Parallelograms
                    (Term, Definition, Result, Additions);
               end if;
            end loop;
         end;
      end loop;
      IO.Put_Line ("Simplified" & Additions'Image & " parallelograms");
      return Result;
   end Simplified_Parallelograms;
   --  returns a copy of Definitions where any previously unidentified offsets
   --  that we can identify via parallelograms have been recorded

   function Cleaned
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      Result : String_To_Instruction_Map := Definitions;
      Size   : Natural := Natural'Last;
   begin
      while Natural (Result.Length) < Size loop
         Size := Natural (Result.Length);
         Result := Cleaned_Edges (Result);
         Result := Cleaned_Middles (Result);
         Result := Cleaned_Offsets (Result);
         Result := Simplified_Parallelograms (Result);
      end loop;
      return Result;
   end Cleaned;
   --  returns a copy of Definitions where new,
   --  previously unknown instructions have been inferred

   Failed_To_Find_Solution : exception;
   --  raised when Locate_By_Sifting fails to find a solution

   package String_To_Location_Maps is new
     Ada.Containers.Indefinite_Hashed_Maps
       (Key_Type        => String,
        Element_Type    => Coordinate,
        Hash            => Ada.Strings.Hash,
        Equivalent_Keys => "=");
   subtype String_To_Location_Map is String_To_Location_Maps.Map;

   procedure Assign_Location
     (Location        : String;
      Definition      : Instruction;
      Known_Locations : in out String_To_Location_Map;
      Removal         : in out String_Set) is
   begin
      case Definition.Kind is
         when Offset  =>
            declare
               Relative : constant Coordinate :=
                 Known_Locations (UBS.To_String (Definition.Relative_To));
            begin
               Known_Locations.Insert
                 (Location,
                  Coordinate'
                    (Relative.X + Definition.Dx, Relative.Y + Definition.Dy));
            end;

         when Between =>

            declare
               First  : constant Coordinate :=
                 Known_Locations (UBS.To_String (Definition.First));
               Second : constant Coordinate :=
                 Known_Locations (UBS.To_String (Definition.Second));
            begin
               Known_Locations.Insert
                 (Location,
                  (Coordinate'
                     ((First.X + Second.X) / 2, (First.Y + Second.Y) / 2)));
            end;

         when Edge    =>
            declare
               Midpoint : constant Coordinate :=
                 Known_Locations (UBS.To_String (Definition.Midpoint));
               Opposite : constant Coordinate :=
                 Known_Locations (UBS.To_String (Definition.Opposite));
            begin
               Known_Locations.Insert
                 (Location,
                  Coordinate'
                    (2 * Midpoint.X - Opposite.X,
                     2 * Midpoint.Y - Opposite.Y));
            end;

         when Equal   =>
            declare
               Equivalents renames Definition.Equivalents;
            begin
               for Other of Equivalents when Known_Locations.Contains (Other)
               loop
                  Known_Locations.Insert
                    (Location, Known_Locations.Element (Other));
                  for Another of Equivalents when Other /= Another loop
                     Known_Locations.Include
                       (Another, Known_Locations.Element (Other));
                     Removal.Include (Another);
                  end loop;
                  --  exit right away because we know it
                  exit;
               end loop;
            end;

         when Known   =>
            null;

      end case;
      Removal.Insert (Location);
   end Assign_Location;
   --  uses Known_Locations to record Location's precise location
   --  according to Definition.Kind. it is assumed that
   --  the relevant location('s/s') position(s) is/are known.

   function Locate_By_Sifting
     (Name : String; Definitions : String_To_Instruction_Map) return Coordinate
   is
      Known_Locations   : String_To_Location_Maps.Map;
      Unknown_Locations : String_Set;
      Removal           : String_Set;
      Locations_Changed : Boolean := True;
   begin
      for Cursor in Definitions.Iterate loop
         Unknown_Locations.Insert (String_To_Instruction_Maps.Key (Cursor));
      end loop;
      while Locations_Changed loop
         Locations_Changed := False;
         Removal.Clear;
         Find_Location : for Location of Unknown_Locations loop
            for Definition of Definitions (Location) loop
               case Definition.Kind is
                  when Known   =>
                     Known_Locations.Insert (Location, Definition.Location);
                     Removal.Insert (Location);
                     Locations_Changed := True;
                     exit Find_Location;

                  when Offset  =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.Relative_To))
                     then
                        Assign_Location
                          (Location, Definition, Known_Locations, Removal);
                        Locations_Changed := True;
                        exit Find_Location;
                     end if;

                  when Between =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.First))
                       and then
                         Known_Locations.Contains
                           (UBS.To_String (Definition.Second))
                     then
                        Assign_Location
                          (Location, Definition, Known_Locations, Removal);
                        Locations_Changed := True;
                        exit Find_Location;
                     end if;

                  when Edge    =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.Midpoint))
                       and then
                         Known_Locations.Contains
                           (UBS.To_String (Definition.Opposite))
                     then
                        Assign_Location
                          (Location, Definition, Known_Locations, Removal);
                        Locations_Changed := True;
                        exit Find_Location;
                     end if;

                  when Equal   =>
                     declare
                        Equivalents renames Definition.Equivalents;
                     begin
                        for Other of
                          Equivalents
                          when Known_Locations.Contains (Other)
                        loop
                           Assign_Location
                             (Location, Definition, Known_Locations, Removal);
                           Locations_Changed := True;
                           exit Find_Location;
                        end loop;
                     end;
               end case;
            end loop;
         end loop Find_Location;
         if Known_Locations.Contains (Name) then
            return Known_Locations (Name);
         end if;
         Unknown_Locations := Unknown_Locations.Difference (Removal);
         if Debugging then
            IO.Put
              ("Increased known locations to" & Known_Locations.Length'Image);
            IO.New_Line;
            IO.Put
              ("Reduced unknown locations to"
               & Unknown_Locations.Length'Image
               & ", removing:");
            for Location of Removal loop
               IO.Put (" " & Location);
            end loop;
            IO.New_Line;
         end if;
      end loop;

      -- nothing after this should happen; it's a bad situation
      IO.Put_Line ("Early termination");
      IO.Put_Line ("Known locations");
      for Cursor in Known_Locations.Iterate loop
         IO.Put_Line
           ("   "
            & String_To_Location_Maps.Key (Cursor)
            & String_To_Location_Maps.Element (Cursor).X'Image
            & String_To_Location_Maps.Element (Cursor).Y'Image);
      end loop;
      IO.Put_Line ("Unknown locations");
      for Location of Unknown_Locations loop
         IO.Put_Line ("   " & Location);
      end loop;
      Put_Definitions (Definitions);
      raise Failed_To_Find_Solution with Name;

   end Locate_By_Sifting;
   --  locates by looking for equivalent locations and assigning them;
   --  apply Cleaned to the Definitions before performing this, or
   --  it will probably fail to find a solution

   Shovel_Location : constant Coordinate :=
     Locate ("SHOVEL", Definitions, []).Location;
   X_Location      : constant Coordinate :=
     Locate_By_Sifting ("X", Cleaned (Definitions));

begin
   IO.Put_Line ("There are" & Definitions.Length'Image & " definitions");
   IO.Put_Line
     ("The shovel is located at"
      & Shovel_Location.X'Image
      & Shovel_Location.Y'Image);
   IO.Put_Line
     ("The barrel of quantum uncertainty is located at"
      & X_Location.X'Image
      & X_Location.Y'Image);
end Day07;
