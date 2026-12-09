pragma Ada_2022;

with Ada.Containers.Indefinite_Hashed_Sets;
with Ada.Containers.Indefinite_Ordered_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

procedure Day07 is

   package IO renames Ada.Text_IO;
   package Int_IO is new IO.Integer_IO (Num => Integer);

   package UBS renames Ada.Strings.Unbounded;
   subtype UBString is UBS.Unbounded_String;

   type Description is (Exact, Offset, Between);

   type Exact_Location is record
      X, Y : Integer;
   end record;

   type Instruction (Kind : Description := Exact) is record
      case Kind is
         when Exact =>
            Location : Exact_Location;

         when Offset =>
            Relative_To : UBString;
            Dx, Dy      : Integer;

         when Between =>
            First, Second : UBString;
      end case;
   end record;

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
      end case;
   end Put_Image;

   package Instruction_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Instruction);
   subtype Instruction_List is Instruction_Lists.Vector;

   package String_To_Instruction_Maps is new
     Ada.Containers.Indefinite_Ordered_Maps
       (Key_Type     => String,
        Element_Type => Instruction_List,
        "="          => Instruction_Lists."=");
   subtype String_To_Instruction_Map is String_To_Instruction_Maps.Map;

   Invalid_Instruction : exception;

   procedure Add
     (Location        : String;
      New_Instruction : Instruction;
      Map             : in out String_To_Instruction_Map) is
   begin
      if Map.Contains (Location) then
         Map (Location).Append (New_Instruction);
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
               when Exact   =>
                  null;

               when Offset  =>
                  Add
                    (UBS.To_String (New_Instruction.Relative_To),
                     Instruction'
                       (Offset,
                        UBS.To_Unbounded_String (Location),
                        -New_Instruction.Dx,
                        -New_Instruction.Dy),
                     Result);

               when Between =>
                  null;
            end case;
         end;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   Definitions : constant String_To_Instruction_Map := Read_Input;

   package String_Sets is new
     Ada.Containers.Indefinite_Hashed_Sets
       (Element_Type        => String,
        Hash                => Ada.Strings.Hash,
        Equivalent_Elements => "=");
   subtype String_Set is String_Sets.Set;

   function Locate
     (Name           : String;
      Dictionary     : String_To_Instruction_Map;
      Passed_Through : String_Set;
      Inset          : Natural := 0) return Exact_Location
   is
      Now_Passed_Through : String_Set := Passed_Through;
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
         for Each in 1 .. Inset loop
            IO.Put ("|");
         end loop;
         IO.Put ("Locating " & Name & " from ");
         for Definition of Definitions loop
            IO.Put ("[");
            Put_Image (Definition);
            IO.Put ("]");
         end loop;
         IO.New_Line;
         for Definition of Definitions loop
            case Definition.Kind is
               when Exact   =>
                  return Definition.Location;

               when Offset  =>
                  if Dictionary.Contains
                       (UBS.To_String (Definition.Relative_To))
                    and then
                      not Passed_Through.Contains
                            (UBS.To_String (Definition.Relative_To))
                  then
                     declare
                        Source : constant Exact_Location :=
                          Locate
                            (UBS.To_String (Definition.Relative_To),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                     begin
                        return
                          Exact_Location'
                            (Source.X + Definition.dX,
                             Source.Y + Definition.dY);
                     end;
                  end if;

               when Between =>
                  if Dictionary.Contains (UBS.To_String (Definition.First))
                    and then
                      Dictionary.Contains (UBS.To_String (Definition.Second))
                  then
                     declare
                        First_Location  : constant Exact_Location :=
                          Locate
                            (UBS.To_String (Definition.First),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                        Second_Location : constant Exact_Location :=
                          Locate
                            (UBS.To_String (Definition.Second),
                             Dictionary,
                             Now_Passed_Through,
                             Inset + 1);
                     begin
                        return
                          Exact_Location'
                            ((First_Location.X + Second_Location.X) / 2,
                             (First_Location.Y + Second_Location.Y) / 2);
                     end;
                  end if;
            end case;
         end loop;
      end;
   end Locate;

   Shovel_Location : constant Exact_Location :=
     Locate ("SHOVEL", Definitions, []);
   TC_Location     : constant Exact_Location := Locate ("TC", Definitions, []);
   --  HVQP_Location   : constant Exact_Location :=
   --    Locate ("HVQP", Definitions, []);
   --  JVC_Location    : constant Exact_Location :=
   --    Locate ("JVC", Definitions, []);
   --  X_Location      : constant Exact_Location := Locate ("X", Definitions, []);

begin
   IO.Put_Line ("There are" & Definitions.Length'Image & " definitions");
   IO.Put_Line
     ("The shovel is located at"
      & Shovel_Location.X'Image
      & Shovel_Location.Y'Image);
   --  IO.Put_Line
   --    ("The barrel of quantum uncertainty is located at"
   --     & X_Location.X'Image
   --     & X_Location.Y'Image);
end Day07;
