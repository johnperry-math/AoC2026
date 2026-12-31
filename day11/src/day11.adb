--  2026 Advent of Code in Ada, day 11: Sprawling Warehouse

pragma Ada_2022;

with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Text_IO;

with Intervals; use Intervals;

procedure Day11 is

   package IO renames Ada.Text_IO;

   Debugging : constant Boolean := False;

   Filename : constant String :=
     (if Debugging then "example.txt" else "input.txt");

   package Big_IO is new IO.Integer_IO (Num => Big_Number);

   --  ----------------------------------------------------------------------
   --  SECTION the command set
   --  ----------------------------------------------------------------------

   type Instruction_Kind is (Incr, Decr, Incr_If, Decr_If);

   type Instruction (Kind : Instruction_Kind := Incr) is record
      Offset : Big_Number;

      case Kind is
         when Incr_If | Decr_If =>
            Guard         : Big_Number;
            Bounded_Above : Boolean;

         when Incr | Decr =>
            null;
      end case;

   end record;

   package Instruction_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Instruction);
   subtype Instruction_List is Instruction_Lists.Vector;

   --  ----------------------------------------------------------------------
   --  SECTION I/O
   --  ----------------------------------------------------------------------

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
            --  if it starts with `a` then it's an increase; otherwise
            --  it's a decrease
            if Line (7) = 'a' then
               Big_IO.Get (Line (13 .. Line'Last), Offset, Position);
               Position := @ + 9;
               New_Instruction := (Kind => Incr, Offset => Offset);
            else
               Big_IO.Get (Line (7 .. Line'Last), Offset, Position);
               Position := @ + 15;
               New_Instruction := (Kind => Decr, Offset => Offset);
            end if;
            --  check for conditional command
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
                    (Kind          => Incr_If,
                     Offset        => New_Instruction.Offset,
                     Guard         => Guard,
                     Bounded_Above => Smaller);
               else
                  New_Instruction :=
                    (Kind          => Decr_If,
                     Offset        => New_Instruction.Offset,
                     Guard         => Guard,
                     Bounded_Above => Smaller);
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
            & (if Value.Bounded_Above then "<" else ">")
            & Value.Guard'Image);
      end if;
      IO.Put (" }");
   end Put_Instruction;

   procedure Put_Instructions (Instructions : Instruction_List) is
   begin
      for Instr of Instructions loop
         Put_Instruction (Instr);
         IO.New_Line;
      end loop;
   end Put_Instructions;

   pragma Unreferenced (Put_Instructions);

   Instructions : constant Instruction_List := Read_Input (Filename);

   --  ----------------------------------------------------------------------
   --  SECTION part 1: forward evaluation of the instructions
   --  ----------------------------------------------------------------------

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
               if Instruction.Bounded_Above then
                  if Result < Instruction.Guard then
                     Result := @ + Instruction.Offset;
                  end if;
               else
                  if Result > Instruction.Guard then
                     Result := @ + Instruction.Offset;
                  end if;

               end if;

            when Decr_If =>
               if Instruction.Bounded_Above then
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

   --  ----------------------------------------------------------------------
   --  SECTION part 2: backward un-evaluation of the instructions
   --  ----------------------------------------------------------------------

   function Unevaluate_Incr
     (Values : Interval; Offset : Big_Number) return Interval
   is (New_Interval (Values.Left - Offset, Values.Right - Offset));
   --  if we got (18, 24) after increasing by 5 then
   --  we started with (13, 19)

   function Unevaluate_Decr
     (Values : Interval; Offset : Big_Number) return Interval
   is (New_Interval (Offset - Values.Right, Offset - Values.Left));
   --  if we got (18, 24) after subtraction from 5 then
   --  we started with (-19,-13)

   package Interval_Lists is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Interval);
   subtype Interval_List is Interval_Lists.Vector;

   function Unevaluate_Incr_If_With_Upper_Bound
     (Values : Interval; Offset, Guard : Big_Number) return Interval_List
   is
      Result : Interval_List;
   begin
      --  PART 1: numbers larger than Guard are preserved
      if Values.Left >= Guard then
         --  Left is larger than Guard; entire interval consistent
         Result.Append (Values);
      elsif Values.Right >= Guard then
         --  Right is larger than Guard, but not Left;
         --  right subinterval consistent
         Result.Append (New_Interval (Guard, Values.Right));
      else
         --  both smaller than Guard; interval entirely inconsistent
         null;
      end if;
      --  PART 2: can only un-apply if preimage is smaller than Guard
      if Values.Right - Offset < Guard then
         --  both smaller than Guard, so entire interval preimage consistent
         Result.Append
           (New_Interval (Values.Left - Offset, Values.Right - Offset));
      elsif Values.Left - Offset < Guard then
         --  Left less offset smaller than Guard, so
         --  left subinterval preimage consistent
         Result.Append (New_Interval (Values.Left - Offset, Guard - 1));
      else
         --  Left less offset larger than Guard, so
         --  entire interval preimage inconsistent
         null;
      end if;
      return Result;
   end Unevaluate_Incr_If_With_Upper_Bound;
   --  acc = acc + x if acc < upper_bound

   function Unevaluate_Incr_If_With_Lower_Bound
     (Values : Interval; Offset, Guard : Big_Number) return Interval_List
   is
      Result : Interval_List;
   begin
      --  PART 1: numbers smaller than Guard are preserved
      if Values.Right <= Guard then
         --  Right is smaller than Guard; entire interval consistent
         Result.Append (Values);
      elsif Values.Left <= Guard then
         --  Left is smaller than Guard, but not Right;
         --  left subinterval consistent
         Result.Append (New_Interval (Values.Left, Guard));
      else
         --  both larger than Guard; interval entirely inconsistent
         null;
      end if;
      --  PART 2: can only un-apply if preimage is larger than Guard
      if Values.Left - Offset > Guard then
         --  both larger than Guard, so entire interval preimage consistent
         Result.Append
           (New_Interval (Values.Left - Offset, Values.Right - Offset));
      elsif Values.Right - Offset > Guard then
         --  Right less offset is larger than Guard, so
         --  right subinterval preimage consistent
         Result.Append (New_Interval (Guard + 1, Values.Right - Offset));
      else
         --  Right less than the offset is smaller than Guard, so
         --  entire interval preimage inconsistent
         null;
      end if;
      return Result;
   end Unevaluate_Incr_If_With_Lower_Bound;
   --  acc = acc + x if acc > lower_bound

   function Unevaluate_Decr_If_With_Upper_Bound
     (Values : Interval; Offset, Guard : Big_Number) return Interval_List
   is
      Result : Interval_List;
   begin
      --  PART 1: numbers larger than Guard are preserved
      if Values.Left >= Guard then
         --  Left is larger than Guard; entire interval consistent
         Result.Append (Values);
      elsif Values.Right >= Guard then
         --  Right is larger than Guard, but not Left;
         --  right subinterval consistent
         Result.Append (New_Interval (Guard, Values.Right));
      else
         --  both smaller than Guard; interval entirely inconsistent
         null;
      end if;
      --  PART 2: can only un-apply if preimage is smaller than Guard
      if Offset - Values.Right < Guard then
         --  both smaller than Guard, so entire interval preimage consistent
         Result.Append
           (New_Interval (Offset - Values.Left, Offset - Values.Right));
      elsif Offset - Values.Left < Guard then
         --  Left less offset smaller than Guard, so
         --  left subinterval preimage consistent
         Result.Append (New_Interval (Offset - Values.Left, Guard - 1));
      else
         --  Left less offset larger than Guard, so
         --  entire interval preimage inconsistent
         null;
      end if;
      return Result;
   end Unevaluate_Decr_If_With_Upper_Bound;
   --  acc = x - a if acc < upper_bound

   function Unevaluate_Decr_If_With_Lower_Bound
     (Values : Interval; Offset, Guard : Big_Number) return Interval_List
   is
      Result : Interval_List;
   begin
      --  PART 1: numbers smaller than Guard are preserved
      if Values.Right <= Guard then
         --  Right is larger than Guard; entire interval preimage consistent
         Result.Append (Values);
      elsif Values.Left <= Guard then
         --  Left is larger than Guard, but not Right;
         --  left subinterval consistent
         Result.Append (New_Interval (Values.Right, Guard));
      else
         --  both larger than Guard; interval entirely inconsistent
         null;
      end if;
      --  PART 2: can only un-apply if preimage is larger than Guard
      if Offset - Values.Left > Guard then
         --  both larger than Guard, so entire interval consistent
         Result.Append
           (New_Interval (Offset - Values.Left, Offset - Values.Right));
      elsif Offset - Values.Right > Guard then
         --  Right less offset larger than Guard, so
         --  right subinterval preimage consistent
         Result.Append (New_Interval (Guard + 1, Offset - Values.Right));
      else
         --  Right less offset smaller than Guard, so
         --  entire interval preimage inconsistent
         null;
      end if;
      return Result;
   end Unevaluate_Decr_If_With_Lower_Bound;
   --  acc = x - a if acc > lower_bound

   function Simplified (Intervals : Interval_List) return Interval_List is
      Source : Interval_List := Intervals;
      Result : Interval_List;
      function Smaller_Left (Left, Right : Interval) return Boolean
      is (Left.Left < Right.Left
          or else (Left.Left = Right.Left and then Left.Right < Right.Right));
      package Lexicographic is new
        Interval_Lists.Generic_Sorting ("<" => Smaller_Left);
   begin
      Lexicographic.Sort (Source);
      for Each of Source loop
         if (not Result.Is_Empty)
           and then Result.Last_Element.Right + 1 >= Each.Left
         then
            Result.Reference (Result.Last).Extend_Right (Each.Right);
         else
            Result.Append (Each);
         end if;
      end loop;
      return Result;
   end Simplified;
   --  simplifies Intervals by sorting them, then combining the ones
   --  that adjoin overlap

   function Unevaluated_Size
     (Value : Big_Number; Instructions : Instruction_List) return Big_Number
   is
      Temp    : Interval_List;
      Current : Interval_List := [New_Interval (Value, Value)];
      Result  : Big_Number := 0;
   begin
      for Instruction of reverse Instructions loop
         Temp.Clear;
         for Value of Current loop
            case Instruction.Kind is
               when Incr    =>
                  Temp.Append (Unevaluate_Incr (Value, Instruction.Offset));

               when Decr    =>
                  Temp.Append (Unevaluate_Decr (Value, Instruction.Offset));

               when Incr_If =>
                  if Instruction.Bounded_Above then
                     Temp.Append
                       (Unevaluate_Incr_If_With_Upper_Bound
                          (Value, Instruction.Offset, Instruction.Guard));
                  else
                     Temp.Append
                       (Unevaluate_Incr_If_With_Lower_Bound
                          (Value, Instruction.Offset, Instruction.Guard));
                  end if;

               when Decr_If =>
                  if Instruction.Bounded_Above then
                     Temp.Append
                       (Unevaluate_Decr_If_With_Upper_Bound
                          (Value, Instruction.Offset, Instruction.Guard));
                  else
                     Temp.Append
                       (Unevaluate_Decr_If_With_Lower_Bound
                          (Value, Instruction.Offset, Instruction.Guard));
                  end if;

            end case;
         end loop;
         Current := Simplified (Temp);
      end loop;
      for Each of Current loop
         Result := @ + Each.Length;
      end loop;
      return Result;
   end Unevaluated_Size;
   --  determines the number of values that will produce Value
   --  when fed to Instructions. uses a reverse loop to determine this
   --  by un-applying Value to the instructions.

begin
   IO.Put_Line
     ("Item number 2026 is at location" & Evaluate (Instructions, 2026)'Image);
   IO.Put_Line
     ("The number of locations that produce 2026 are"
      & Unevaluated_Size (2026, Instructions)'Image);
end Day11;
