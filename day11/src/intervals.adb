package body Intervals is

   function New_Interval (First, Second : Big_Number) return Interval
   is (Interval'
         (Big_Number'Min (First, Second), Big_Number'Max (First, Second)));

   function Left (Self : Interval) return Big_Number
   is (Self.Start);

   function Right (Self : Interval) return Big_Number
   is (Self.Stop);

   function Length (Self : Interval) return Big_Number
   is (Self.Right - Self.Left + 1);

   procedure Extend_Right (Self : in out Interval; New_Right : Big_Number) is
   begin
      Self.Stop := New_Right;
   end Extend_Right;

   procedure Put_Interval
     (Buffer : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class;
      Value  : Interval) is
   begin
      Buffer.Put ("[" & Value.Left'Image & "," & Value.Right'Image & " ]");
   end Put_Interval;

end Intervals;
