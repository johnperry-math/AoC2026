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

   Debugging : constant Boolean := False;

   package String_Sets is new
     Ada.Containers.Indefinite_Hashed_Sets
       (Element_Type        => String,
        Hash                => Ada.Strings.Hash,
        Equivalent_Elements => "=");
   subtype String_Set is String_Sets.Set;

   type Description is (Exact, Offset, Between, Edge, Equal);

   type Exact_Location is record
      X, Y : Integer;
   end record;

   function "<" (Left, Right : Exact_Location) return Boolean
   is (Left.X < Right.X or else (Left.X = Right.X and then Left.Y < Right.Y));

   type Instruction (Kind : Description := Exact) is record
      case Kind is
         when Exact =>
            Location : Exact_Location;

         when Offset =>
            Relative_To : UBString;
            Dx, Dy      : Integer;

         when Between =>
            First, Second : UBString;

         when Edge =>
            Midpoint, Opposite : UBString;

         when Equal =>
            Equivalents : String_Set;

      end case;
   end record;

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

   function "<" (Left, Right : Instruction) return Boolean
   is (Left.Kind < Right.Kind
       or else
         (Left.Kind = Right.Kind
          and then
            (case Left.Kind is
               when Exact   => Left.Location < Right.Location,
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

   procedure Put_Image (Self : Instruction) is
   begin
      case Self.Kind is
         when Exact   =>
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

   package Instruction_Sets is new
     Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Instruction);
   subtype Instruction_Set is Instruction_Sets.Set;

   package String_To_Instruction_Maps is new
     Ada.Containers.Indefinite_Ordered_Maps
       (Key_Type     => String,
        Element_Type => Instruction_Set,
        "="          => Instruction_Sets."=");
   subtype String_To_Instruction_Map is String_To_Instruction_Maps.Map;

   Invalid_Instruction : exception;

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
            case Line (Position + 4) is
               when '-' | '+' =>
                  declare
                     dX, dY : Integer;
                  begin
                     Int_IO.Get
                       (Line (Position + 4 .. Line'Last), dX, Position);
                     Int_IO.Get
                       (Line (Position + 2 .. Line'Last), dY, Position);
                     declare
                        Relative_To : constant String :=
                          Line (Position + 7 .. Line'Last);
                     begin
                        New_Instruction :=
                          Instruction'
                            (Offset,
                             UBS.To_Unbounded_String (Relative_To),
                             dX,
                             dY);
                     end;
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
                     New_Instruction :=
                       Instruction'
                         (Between,
                          UBS.To_Unbounded_String (First),
                          UBS.To_Unbounded_String (Second));
                  end;

               when 'a'       =>
                  declare
                     X, Y : Integer;
                  begin
                     Int_IO.Get
                       (Line (Position + 7 .. Line'Last), X, Position);
                     Int_IO.Get
                       (Line (Position + 2 .. Line'Last), Y, Position);
                     New_Instruction :=
                       Instruction'(Exact, Exact_Location'(X, Y));
                  end;

               when others    =>
                  raise Invalid_Instruction with Line;
            end case;
            Add (Location, New_Instruction, Result);
            case New_Instruction.Kind is
               when Exact        =>
                  null;

               when Offset       =>
                  Add
                    (UBS.To_String (New_Instruction.Relative_To),
                     Instruction'
                       (Offset,
                        UBS.To_Unbounded_String (Location),
                        -New_Instruction.Dx,
                        -New_Instruction.Dy),
                     Result);

               when Between      =>
                  Add
                    (UBS.To_String (New_Instruction.First),
                     Instruction'
                       (Kind     => Edge,
                        Midpoint => UBS.To_Unbounded_String (Location),
                        Opposite => New_Instruction.Second),
                     Result);
                  Add
                    (UBS.To_String (New_Instruction.Second),
                     Instruction'
                       (Kind     => Edge,
                        Midpoint => UBS.To_Unbounded_String (Location),
                        Opposite => New_Instruction.First),
                     Result);

               when Edge | Equal =>
                  null;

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

   Definitions : constant String_To_Instruction_Map := Read_Input;

   type Maybe_Location (Has_Value : Boolean := False) is record
      case Has_Value is
         when True =>
            Location : Exact_Location;

         when False =>
            null;
      end case;
   end record;

   function Locate
     (Name           : String;
      Dictionary     : String_To_Instruction_Map;
      Passed_Through : String_Set;
      Inset          : Natural := 0) return Maybe_Location
   is
      Now_Passed_Through : String_Set := Passed_Through;
      Result             : Maybe_Location;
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
               when Exact   =>
                  return
                    Maybe_Location'
                      (Has_Value => True, Location => Definition.Location);

               when Offset  =>
                  if Dictionary.Contains
                       (UBS.To_String (Definition.Relative_To))
                    and then
                      not Passed_Through.Contains
                            (UBS.To_String (Definition.Relative_To))
                  then
                     declare
                        Source : constant Maybe_Location :=
                          Locate
                            (UBS.To_String (Definition.Relative_To),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                     begin
                        if Source.Has_Value then
                           return
                             Maybe_Location'
                               (Has_Value => True,
                                Location  =>
                                  (Source.Location.X + Definition.Dx,
                                   Source.Location.Y + Definition.Dy));
                        end if;
                     end;
                  end if;

               when Between =>
                  if Dictionary.Contains (UBS.To_String (Definition.First))
                    and then
                      Dictionary.Contains (UBS.To_String (Definition.Second))
                    and then
                      not Passed_Through.Contains
                            (UBS.To_String (Definition.First))
                    and then
                      not Passed_Through.Contains
                            (UBS.To_String (Definition.Second))
                  then
                     declare
                        First_Location  : constant Maybe_Location :=
                          Locate
                            (UBS.To_String (Definition.First),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                        Second_Location : constant Maybe_Location :=
                          Locate
                            (UBS.To_String (Definition.Second),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                     begin
                        if First_Location.Has_Value
                          and then Second_Location.Has_Value
                        then
                           return
                             Maybe_Location'
                               (Has_Value => True,
                                Location  =>
                                  ((First_Location.Location.X
                                    + Second_Location.Location.X)
                                   / 2,
                                   (First_Location.Location.Y
                                    + Second_Location.Location.Y)
                                   / 2));
                        end if;
                     end;
                  end if;

               when Edge    =>
                  null;

               when Equal   =>
                  for Other of Definition.Equivalents loop
                     if Dictionary.Contains (Other)
                       and then not Passed_Through.Contains (Other)
                     then
                        declare
                           Source : constant Maybe_Location :=
                             Locate
                               (Other, Dictionary, Passed_Through, Inset + 1);
                        begin
                           if Source.Has_Value then
                              return Source;
                           end if;
                        end;
                     end if;
                  end loop;

            end case;
         end loop;
      end;
      return Result;
   end Locate;

   package String_To_String_Set_Maps is new
     Ada.Containers.Indefinite_Hashed_Maps
       (Key_Type        => String,
        Element_Type    => String_Set,
        Hash            => Ada.Strings.Hash,
        Equivalent_Keys => "=",
        "="             => String_Sets."=");
   subtype String_To_String_Set_Map is String_To_String_Set_Maps.Map;

   procedure Define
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
   end Define;

   function Perform_Replacements
     (Definitions  : String_To_Instruction_Map;
      Replacements : String_To_String_Set_Map) return String_To_Instruction_Map
   is
      Result : String_To_Instruction_Map := Definitions;
   begin
      for Cursor in Replacements.Iterate loop
         declare
            Term          : constant String :=
              String_To_String_Set_Maps.Key (Cursor);
            Values        : constant String_Set :=
              String_To_String_Set_Maps.Element (Cursor);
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

   function Cleaned_Offsets
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      Result       : String_To_Instruction_Map := Definitions;
      Replacements : String_To_String_Set_Map;
   begin
      IO.Put_Line
        ("Offsets starting with" & Definitions.Length'Image & " definitions");
      for Definition of Result loop
         for First of Definition when First.Kind = Offset loop
            for Second of
              Definition
              when Second.Kind = Offset and then Second /= First
            loop
               if First.Dx = Second.Dx and then First.Dy = Second.Dy then
                  Define
                    (UBS.To_String (First.Relative_To),
                     UBS.To_String (Second.Relative_To),
                     Replacements);
               end if;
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

   function Cleaned_Middles
     (Definitions : String_To_Instruction_Map) return String_To_Instruction_Map
   is
      --  if A appears between B and C and A' appears between B and C,
      --  then A must be the same as A', so replace A by A'
      Result                : String_To_Instruction_Map := Definitions;
      use all type UBS.Unbounded_String;
      Replacements          : String_To_String_Set_Map;
      First_Def, Second_Def : Instruction_Set;
   begin
      IO.Put_Line
        ("Middles starting with" & Result.Length'Image & " definitions");
      for First_Cursor in Result.Iterate loop
         declare
            First_Key : constant String :=
              String_To_Instruction_Maps.Key (First_Cursor);
         begin
            First_Def := Result.Element (First_Key);
            for First_Alt of First_Def when First_Alt.Kind = Between loop
               for Second_Cursor in Result.Iterate loop
                  declare
                     Second_Key : constant String :=
                       String_To_Instruction_Maps.Key (Second_Cursor);
                  begin
                     if First_Key /= Second_Key then
                        Second_Def := Result.Element (Second_Key);
                        for Second_Alt of
                          Second_Def
                          when Second_Alt.Kind = Between
                        loop
                           if (First_Alt.First = Second_Alt.First
                               and then First_Alt.Second = Second_Alt.Second)
                             or else
                               (First_Alt.First = Second_Alt.Second
                                and then First_Alt.Second = Second_Alt.First)
                           then
                              Define (First_Key, Second_Key, Replacements);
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
                  Define
                    (UBS.To_String (First.Second),
                     UBS.To_String (Second.Second),
                     Replacements);
               elsif First.First = Second.Second then
                  Define
                    (UBS.To_String (First.Second),
                     UBS.To_String (Second.First),
                     Replacements);
               elsif First.Second = Second.First then
                  Define
                    (UBS.To_String (First.First),
                     UBS.To_String (Second.Second),
                     Replacements);
               elsif First.Second = Second.Second then
                  Define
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
            for Definition of Entries loop
               if Definition.Kind = Between
                 and then
                   Definitions.Contains (UBS.To_String (Definition.First))
                 and then
                   Definitions.Contains (UBS.To_String (Definition.Second))
               then
                  declare
                     First          : constant String :=
                       UBS.To_String (Definition.First);
                     Second         : constant String :=
                       UBS.To_String (Definition.Second);
                     First_Entries  :
                       constant String_To_Instruction_Maps
                                  .Constant_Reference_Type :=
                         Result.Constant_Reference (First);
                     Second_Entries :
                       constant String_To_Instruction_Maps
                                  .Constant_Reference_Type :=
                         Result.Constant_Reference (Second);
                  begin
                     Outer : for First_Entry of
                       First_Entries
                       when First_Entry.Kind = Offset
                     loop
                        for Second_Entry of
                          Second_Entries
                          when Second_Entry.Kind = Offset
                        loop
                           if First_Entry.Dx = Second_Entry.Dx
                             and then First_Entry.Dy = Second_Entry.Dy
                           then
                              for Inner_Cursor in Result.Iterate loop
                                 declare
                                    Candidate  : constant String :=
                                      String_To_Instruction_Maps.Key
                                        (Inner_Cursor);
                                    Alternates : constant Instruction_Set :=
                                      String_To_Instruction_Maps.Element
                                        (Inner_Cursor);
                                 begin
                                    if Candidate /= Term then
                                       for Alternate of Alternates loop
                                          if Alternate.Kind = Between
                                            and then
                                              ((Alternate.First
                                                = First_Entry.Relative_To
                                                and then
                                                  Alternate.Second
                                                  = Second_Entry.Relative_To)
                                               or else
                                                 (Alternate.First
                                                  = Second_Entry.Relative_To
                                                  and then
                                                    Alternate.Second
                                                    = First_Entry.Relative_To))
                                          then
                                             Result (Term).Include
                                               (Instruction'
                                                  (Offset,
                                                   UBS.To_Unbounded_String
                                                     (Candidate),
                                                   First_Entry.Dx,
                                                   First_Entry.Dy));
                                             Result (Candidate).Include
                                               (Instruction'
                                                  (Offset,
                                                   UBS.To_Unbounded_String
                                                     (Term),
                                                   -First_Entry.Dx,
                                                   -First_Entry.Dy));
                                             Additions := @ + 1;
                                          end if;
                                       end loop;
                                    end if;
                                 end;
                              end loop;
                           end if;
                        end loop;
                     end loop Outer;
                  end;
               end if;
            end loop;
         end;
      end loop;
      IO.Put_Line ("Simplified" & Additions'Image & " parallelograms");
      return Result;
   end Simplified_Parallelograms;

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

   Failed_To_Find_Solution : exception;

   function Locate_By_Sifting
     (Name : String; Definitions : String_To_Instruction_Map)
      return Exact_Location
   is
      package String_To_Location_Maps is new
        Ada.Containers.Indefinite_Hashed_Maps
          (Key_Type        => String,
           Element_Type    => Exact_Location,
           Hash            => Ada.Strings.Hash,
           Equivalent_Keys => "=");
      Known_Locations     : String_To_Location_Maps.Map;
      Unknown_Locations   : String_Set;
      Removal             : String_Set;
      Locations_Changed   : Boolean := True;
      Working_Definitions : String_To_Instruction_Map := Definitions;
   begin
      for Cursor in Working_Definitions.Iterate loop
         Unknown_Locations.Insert (String_To_Instruction_Maps.Key (Cursor));
      end loop;
      while Locations_Changed loop
         Locations_Changed := False;
         Removal.Clear;
         Find_Location : for Location of Unknown_Locations loop
            for Definition of Working_Definitions (Location) loop
               case Definition.Kind is
                  when Exact   =>
                     Known_Locations.Insert (Location, Definition.Location);
                     Removal.Insert (Location);
                     Locations_Changed := True;
                     exit Find_Location;

                  when Offset  =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.Relative_To))
                     then
                        declare
                           Relative : constant Exact_Location :=
                             Known_Locations
                               (UBS.To_String (Definition.Relative_To));
                        begin
                           Known_Locations.Insert
                             (Location,
                              Exact_Location'
                                (Relative.X + Definition.Dx,
                                 Relative.Y + Definition.Dy));
                           Removal.Insert (Location);
                           Locations_Changed := True;
                           exit Find_Location;
                        end;
                     end if;

                  when Between =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.First))
                       and then
                         Known_Locations.Contains
                           (UBS.To_String (Definition.Second))
                     then
                        declare
                           First  : constant Exact_Location :=
                             Known_Locations
                               (UBS.To_String (Definition.First));
                           Second : constant Exact_Location :=
                             Known_Locations
                               (UBS.To_String (Definition.Second));
                        begin
                           Known_Locations.Insert
                             (Location,
                              (Exact_Location'
                                 ((First.X + Second.X) / 2,
                                  (First.Y + Second.Y) / 2)));
                           Removal.Insert (Location);
                           Locations_Changed := True;
                           exit Find_Location;
                        end;
                     end if;

                  when Edge    =>
                     if Known_Locations.Contains
                          (UBS.To_String (Definition.Midpoint))
                       and then
                         Known_Locations.Contains
                           (UBS.To_String (Definition.Opposite))
                     then
                        declare
                           Midpoint : constant Exact_Location :=
                             Known_Locations
                               (UBS.To_String (Definition.Midpoint));
                           Opposite : constant Exact_Location :=
                             Known_Locations
                               (UBS.To_String (Definition.Opposite));
                        begin
                           Known_Locations.Insert
                             (Location,
                              Exact_Location'
                                (2 * Midpoint.X - Opposite.X,
                                 2 * Midpoint.Y - Opposite.Y));
                           Removal.Insert (Location);
                           Locations_Changed := True;
                           exit Find_Location;
                        end;
                     end if;

                  when Equal   =>
                     declare
                        Equivalents : constant String_Set :=
                          Definition.Equivalents;
                     begin
                        for Other of Equivalents loop
                           if Known_Locations.Contains (Other) then
                              IO.Put_Line
                                ("Found "
                                 & Location
                                 & " at "
                                 & Other
                                 & Known_Locations (Other).X'Image
                                 & Known_Locations (Other).Y'Image);
                              Known_Locations.Insert
                                (Location, Known_Locations.Element (Other));
                              Removal.Insert (Location);
                              Locations_Changed := True;
                              for Another of Equivalents when Other /= Another
                              loop
                                 Known_Locations.Include
                                   (Another, Known_Locations.Element (Other));
                                 Removal.Include (Another);
                              end loop;
                              exit Find_Location;
                           end if;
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
      Put_Definitions (Working_Definitions);
      raise Failed_To_Find_Solution with Name;
   end Locate_By_Sifting;

   Shovel_Location : constant Exact_Location :=
     Locate ("SHOVEL", Definitions, []).Location;
   X_Location      : constant Exact_Location :=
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
