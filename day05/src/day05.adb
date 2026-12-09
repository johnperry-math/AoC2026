pragma Ada_2022;

with Ada.Containers.Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Containers.Vectors;
with Ada.Strings.Fixed;
with Ada.Text_IO;

procedure Day05 is

   package IO renames Ada.Text_IO;

   Doing_Example : constant Boolean := False;

   type Functionality is (Append, Backspace, Divide, Multiply, Octal, Replace);

   subtype Digit is Natural range 0 .. 9;

   type Microwave_Button (Kind : Functionality := Backspace) is record
      case Kind is
         when Append =>
            Value : Digit;

         when Backspace | Octal =>
            null;

         when Divide =>
            Divisor : Digit;

         when Multiply =>
            Factor : Digit;

         when Replace =>
            Target, Replacement : Digit;
      end case;
   end record;

   type Machine_Number is range 0 .. 2 ** 64 - 1;
   package MN_IO is new IO.Integer_IO (Num => Machine_Number);

   function To_Octal (Value : Machine_Number) return Machine_Number is
      Result : Machine_Number;
   begin
      declare
         Temp  : String (1 .. 30) := [others => ' '];
         Index : Positive;
      begin
         MN_IO.Put (Temp, Value, Base => 8);
         Index := Ada.Strings.Fixed.Index (Temp, "#", Temp'First);
         Result := Machine_Number'Value (Temp (Index + 1 .. Temp'Last - 1));
      end;
      return Result;
   end To_Octal;

   function Replace
     (Input : Machine_Number; Target, Replacement : Digit)
      return Machine_Number
   is
      Copy       : Machine_Number := Input;
      Result     : Machine_Number := 0;
      Multiplier : Machine_Number := 1;
      Unit       : Digit;
   begin
      if Input = 0 and then Target = 0 then
         Result := Machine_Number (Replacement);
      else
         while Copy /= 0 loop
            Unit := Digit (Copy mod 10);
            Copy := @ / 10;
            if Unit = Target then
               Result := @ + Machine_Number (Replacement) * Multiplier;
            else
               Result := @ + Machine_Number (Unit) * Multiplier;
            end if;
            Multiplier := @ * 10;
         end loop;
      end if;
      return Result;
   end Replace;

   function Apply
     (Button : Microwave_Button; Input : Machine_Number) return Machine_Number
   is (case Button.Kind is
         when Append    => Input * 10 + Machine_Number (Button.Value),

         when Backspace => Input / 10,
         when Divide    => Input / Machine_Number (Button.Divisor),
         when Multiply  => Input * Machine_Number (Button.Factor),
         when Octal     => To_Octal (Input),
         when Replace   => Replace (Input, Button.Target, Button.Replacement));

   function Apply_With_At_Most_Four_Digits
     (Button : Microwave_Button; Input : Machine_Number) return Machine_Number
   is
      Result : constant Machine_Number :=
        (case Button.Kind is
           when Append    => Input * 10 + Machine_Number (Button.Value),

           when Backspace => Input / 10,
           when Divide    => Input / Machine_Number (Button.Divisor),
           when Multiply  => Input * Machine_Number (Button.Factor),
           when Octal     => To_Octal (Input),
           when Replace   =>
             Replace (Input, Button.Target, Button.Replacement));
   begin
      return (if Result <= 9999 then Result else Input);
   end Apply_With_At_Most_Four_Digits;

   Octal_Test       : constant Machine_Number := 27;
   Replacement_Test : constant Machine_Number := 13345369;

   package Button_Lists is new
     Ada.Containers.Vectors
       (Index_Type   => Positive,
        Element_Type => Microwave_Button);
   subtype Button_List is Button_Lists.Vector;

   Invalid_Button : exception;

   function Read_Input return Button_List is
      Input    : IO.File_Type;
      Result   : Button_List;
      Filename : constant String :=
        (if Doing_Example then "example.txt" else "input.txt");
   begin
      IO.Open (Input, IO.In_File, Filename);
      declare
         Line      : constant String := IO.Get_Line (Input);
         Btn_Begin : Natural := 1;
      begin
         loop
            case Line (Btn_Begin + 1) is
               when '0' .. '9' =>
                  if Line (Btn_Begin + 2) = ']' then
                     Result.Append
                       (Microwave_Button'
                          (Kind  => Append,
                           Value =>
                             Digit'Value
                               (Line (Btn_Begin + 1 .. Btn_Begin + 1))));
                  else
                     Result.Append
                       (Microwave_Button'
                          (Replace,
                           Digit'Value (Line (Btn_Begin + 1 .. Btn_Begin + 1)),
                           Digit'Value
                             (Line (Btn_Begin + 4 .. Btn_Begin + 4))));
                  end if;

               when 'b'        =>
                  Result.Append (Microwave_Button'(Kind => Backspace));

               when '/'        =>
                  Result.Append
                    (Microwave_Button'
                       (Divide,
                        Divisor =>
                          Digit'Value
                            (Line (Btn_Begin + 2 .. Btn_Begin + 2))));

               when '*'        =>
                  Result.Append
                    (Microwave_Button'
                       (Multiply,
                        Factor =>
                          Digit'Value
                            (Line (Btn_Begin + 2 .. Btn_Begin + 2))));

               when 'o'        =>
                  Result.Append (Microwave_Button'(Kind => Octal));

               when others     =>
                  raise Invalid_Button with Line (Btn_Begin .. Line'Last);
            end case;
            Btn_Begin := Ada.Strings.Fixed.Index (Line, "[", Btn_Begin + 1);
            exit when Btn_Begin = 0;
         end loop;
      end;
      IO.Close (Input);
      return Result;
   end Read_Input;

   function Button_Image (Button : Microwave_Button) return String
   is (case Button.Kind is
         when Append    => "[" & Button.Value'Image & "]",
         when Backspace => "[bksp]",
         when Divide    => "[/" & Button.Divisor'Image & "]",
         when Multiply  => "[*" & Button.Factor'Image & "]",
         when Octal     => "[oct]",
         when Replace   =>
           "[" & Button.Target'Image & "->" & Button.Replacement'Image & "]");
   pragma Unreferenced (Button_Image);

   Buttons : Button_List := Read_Input;

   package Natural_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Machine_Number);

   function Num_Nums_Avail_3_Presses
     (Buttons : Button_List) return Machine_Number
   is
      Options : Natural_Sets.Set;
   begin
      for First_Press in Buttons.First_Index .. Buttons.Last_Index loop
         declare
            Result : Machine_Number := 0;
         begin
            Result := Apply (Buttons (First_Press), Result);
            Options.Include (Result);
         end;
      end loop;
      for First_Press in Buttons.First_Index .. Buttons.Last_Index loop
         for Second_Press in Buttons.First_Index .. Buttons.Last_Index loop
            declare
               Result : Machine_Number := 0;
            begin
               Result := Apply (Buttons (First_Press), Result);
               Result := Apply (Buttons (Second_Press), Result);
               Options.Include (Result);
            end;
         end loop;
      end loop;
      for First_Press in Buttons.First_Index .. Buttons.Last_Index loop
         for Second_Press in Buttons.First_Index .. Buttons.Last_Index loop
            for Third_Press in Buttons.First_Index .. Buttons.Last_Index loop
               declare
                  Result : Machine_Number := 0;
               begin
                  Result := Apply (Buttons (First_Press), Result);
                  Result := Apply (Buttons (Second_Press), Result);
                  Result := Apply (Buttons (Third_Press), Result);
                  Options.Include (Result);
               end;
            end loop;
         end loop;
      end loop;
      return Options'Reduce ("+", 0);
   end Num_Nums_Avail_3_Presses;

   package Sequence_Queue_Interfaces is new
     Ada.Containers.Synchronized_Queue_Interfaces
       (Element_Type => Button_List);
   package Sequence_Queues is new
     Ada.Containers.Unbounded_Synchronized_Queues
       (Queue_Interfaces => Sequence_Queue_Interfaces);
   subtype Sequence_Queue is Sequence_Queues.Queue;

   procedure Extend_And_Enqueue
     (Queue : in out Sequence_Queue; Sequence, Options : Button_List)
   is
      Result : Button_List;
   begin
      for Option of Options loop
         Result := Sequence;
         Result.Append (Option);
         Queue.Enqueue (Result);
         --  case Kind is
         --     when Append    =>
         --        for Num in Digit loop
         --           Result := Sequence;
         --           Result.Append (Microwave_Button'(Append, Num));
         --           Queue.Enqueue (Result);
         --        end loop;

         --     when Backspace =>
         --        Result := Sequence;
         --        Result.Append (Microwave_Button'(Kind => Backspace));
         --        Queue.Enqueue (Result);

         --     when Divide    =>
         --        for Num in 1 .. 9 loop
         --           Result := Sequence;
         --           Result.Append (Microwave_Button'(Divide, Num));
         --           Queue.Enqueue (Result);
         --        end loop;

         --     when Multiply  =>
         --        for Num in 1 .. 9 loop
         --           Result := Sequence;
         --           Result.Append (Microwave_Button'(Multiply, Num));
         --           Queue.Enqueue (Result);
         --        end loop;

         --     when Octal     =>
         --        Result := Sequence;
         --        Result.Append (Microwave_Button'(Kind => Octal));
         --        Queue.Enqueue (Result);

         --     when Replace   =>
         --        for Target in Digit loop
         --           for Replacement in Digit loop
         --              Result := Sequence;
         --              Result.Append
         --                (Microwave_Button'
         --                   (Kind        => Replace,
         --                    Target      => Target,
         --                    Replacement => Replacement));
         --              Queue.Enqueue (Result);
         --           end loop;
         --        end loop;
         --  end case;
      end loop;
   end Extend_And_Enqueue;

   function Num_Nums_Avail_Any_Presses
     (Buttons : Button_List) return Machine_Number
   is
      To_Do                : Sequence_Queue;
      Options              : Natural_Sets.Set;
      Pointless_Iterations : Natural := 0;
      Termination          : constant Natural := 100_000;
   begin
      Extend_And_Enqueue (To_Do, [], Buttons);
      while Natural (To_Do.Current_Use) > 0 loop
         declare
            Sequence : Button_List;
            Value    : Machine_Number := 0;
         begin
            To_Do.Dequeue (Sequence);
            for Button of Sequence loop
               Value := Apply_With_At_Most_Four_Digits (Button, Value);
               --  IO.Put (Button_Image (Button) & " ");
            end loop;
            --  IO.Put_Line (":" & Value'Image);
            if Options.Contains (Value) then
               Pointless_Iterations := @ + 1;
               if Pointless_Iterations = Termination then
                  IO.Put_Line ("Early termination");
                  exit;
               end if;
            else
               Options.Insert (Value);
               Pointless_Iterations := 0;
               Extend_And_Enqueue (To_Do, Sequence, Buttons);
            end if;
         end;
      end loop;
      IO.Put_Line
        ("There were at most" & To_Do.Peak_Use'Image & " items in the queue");
      return Options'Reduce ("+", 0);
   end Num_Nums_Avail_Any_Presses;

begin
   IO.Put_Line
     ("Octal of" & Octal_Test'Image & ":" & To_Octal (Octal_Test)'Image);
   IO.Put_Line
     ("Replace 3 by 7 in"
      & Replacement_Test'Image
      & ":"
      & Replace (Replacement_Test, 3, 7)'Image);
   IO.Put_Line
     ("With 3 presses,"
      & Num_Nums_Avail_3_Presses (Buttons)'Image
      & " numbers are available");
   --  15298 too low
   --  16068 too low
   IO.Put_Line
     ("With any number of presses,"
      & Num_Nums_Avail_Any_Presses (Buttons)'Image
      & " are available");
end Day05;
