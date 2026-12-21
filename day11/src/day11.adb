pragma Ada_2022;

with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Ordered_Sets;
with Ada.Text_IO;

procedure Day11 is

   package IO renames Ada.Text_IO;

   Debugging : constant Boolean := True;

   Filename : constant String :=
     (if Debugging then "example.txt" else "input.txt");

   type Big_Number is range -2 ** 64 .. 2 ** 64 - 1;

   package Big_IO is new IO.Integer_IO (Num => Big_Number);

   type Instruction_Kind is (Incr, Decr, Incr_If, Decr_If);

   type Instruction (Kind : Instruction_Kind := Incr) is record
      Offset : Big_Number;

      case Kind is
         when Incr_If | Decr_If =>
            Guard        : Big_Number;
            When_Smaller : Boolean;

         when Incr | Decr =>
            null;
      end case;

   end record;

   package Instruction_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Instruction);
   subtype Instruction_List is Instruction_Lists.Vector;

   Invalid_Input : exception;

   function Read_Input (Filename : String) return Instruction_List is
      Result : Instruction_List;
      Input  : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, Filename);
      while not IO.End_Of_File (Input) loop
         declare
            Line            : constant String := IO.Get_Line (Input);
            Offset, Guard   : Big_Number;
            Position        : Positive;
            Smaller         : Boolean;
            New_Instruction : Instruction := (Incr, 0);
         begin
            if Line (7) = 'a' then
               Big_IO.Get (Line (13 .. Line'Last), Offset, Position);
               Position := @ + 9;
               New_Instruction := (Kind => Incr, Offset => Offset);
            else
               Big_IO.Get (Line (7 .. Line'Last), Offset, Position);
               Position := @ + 15;
               New_Instruction := (Kind => Decr, Offset => Offset);
            end if;
            if Position < Line'Length then
               if Line (Position) = '<' then
                  Smaller := True;
               elsif Line (Position) = '>' then
                  Smaller := False;
               else
                  raise Invalid_Input;
               end if;
               Position := @ + 2;
               Big_IO.Get (Line (Position .. Line'Last), Guard, Position);
               if New_Instruction.Kind = Incr then
                  New_Instruction :=
                    (Kind         => Incr_If,
                     Offset       => New_Instruction.Offset,
                     Guard        => Guard,
                     When_Smaller => Smaller);
               else
                  New_Instruction :=
                    (Kind         => Decr_If,
                     Offset       => New_Instruction.Offset,
                     Guard        => Guard,
                     When_Smaller => Smaller);
               end if;
            end if;
            Result.Append (New_Instruction);
         end;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   procedure Put_Instruction (Value : Instruction) is
   begin
      IO.Put ("{ " & Value.Kind'Image & " by" & Value.Offset'Image);
      if Value.Kind = Incr_If or else Value.Kind = Decr_If then
         IO.Put
           (" if "
            & (if Value.When_Smaller then "<" else ">")
            & Value.Guard'Image);
      end if;
      IO.Put (" }");
   end Put_Instruction;

   pragma Unreferenced (Put_Instruction);

   procedure Put_Instructions (Instructions : Instruction_List) is
   begin
      for Instr of Instructions loop
         Put_Instruction (Instr);
         IO.New_Line;
      end loop;
   end Put_Instructions;

   Instructions : constant Instruction_List := Read_Input (Filename);

   function Evaluate
     (Instructions : Instruction_List; Initial_Value : Big_Number)
      return Big_Number
   is
      Result : Big_Number := Initial_Value;
   begin
      for Instruction of Instructions loop
         case Instruction.Kind is
            when Incr    =>
               Result := @ + Instruction.Offset;

            when Decr    =>
               Result := Instruction.Offset - @;

            when Incr_If =>
               if Instruction.When_Smaller then
                  if Result < Instruction.Guard then
                     Result := @ + Instruction.Offset;
                  end if;
               else
                  if Result > Instruction.Guard then
                     Result := @ + Instruction.Offset;
                  end if;

               end if;

            when Decr_If =>
               if Instruction.When_Smaller then
                  if Result < Instruction.Guard then
                     Result := Instruction.Offset - @;
                  end if;
               else
                  if Result > Instruction.Guard then
                     Result := Instruction.Offset - @;
                  end if;

               end if;

         end case;
      end loop;
      return Result;
   end Evaluate;

   package Big_Number_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Big_Number);
   subtype Big_Number_Set is Big_Number_Sets.Set;

   function Unevaluate
     (Value : Big_Number; Instr : Instruction) return Big_Number_Set
   is
      Result : Big_Number_Set;
      Second : Big_Number;
   begin
      case Instr.Kind is
         when Incr              =>
            Result := [Value - Instr.Offset];

         when Decr              =>
            Result := [Instr.Offset - Value];

         when Incr_If | Decr_If =>
            Second :=
              (if Instr.Kind = Incr_If
               then Value - Instr.Offset
               else Instr.Offset - Value);
            if Instr.When_Smaller then
               if Value >= Instr.Guard then
                  if Second < Instr.Guard then
                     Result := [Value, Second];
                  else
                     Result := [Value];
                  end if;
               elsif Second < Instr.Guard then
                  Result := [Second];
               end if;
            else
               if Value <= Instr.Guard then
                  if Second > Instr.Guard then
                     Result := [Value, Second];
                  else
                     Result := [Value];
                  end if;
               elsif Second > Instr.Guard then
                  Result := [Second];
               end if;
            end if;

      end case;
      return Result;
   end Unevaluate;

   function Unevaluate
     (Value : Big_Number; Instructions : Instruction_List)
      return Big_Number_Set
   is
      Temp               : Big_Number_Set;
      Result             : Big_Number_Set := [Value];
      Number_Consecutive : Natural := 0;
      Last_Value         : Big_Number := Big_Number'First;
      Iterations         : Natural := 0;
   begin
      for Instruction of reverse Instructions loop
         Temp.Clear;
         for Value of Result loop
            Temp.Union (Unevaluate (Value, Instruction));
         end loop;
         Result := Temp;
      end loop;
      return Result;
   end Unevaluate;

begin
   IO.Put_Line
     ("Item number 2026 is at location" & Evaluate (Instructions, 2026)'Image);
   IO.Put_Line
     ("The number of locations that produce 2026 are"
      & Unevaluate (2026, Instructions).Length'Image);
end Day11;
