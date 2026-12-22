pragma Ada_2022;

with Ada.Strings.Text_Buffers;

package Intervals is

   type Big_Number is range -2 ** 64 .. 2 ** 64 - 1;

   type Interval is tagged private with Put_Image => Put_Interval;

   function New_Interval (First, Second : Big_Number) return Interval;

   function Left (Self : Interval) return Big_Number;

   function Right (Self : Interval) return Big_Number;

   function Length (Self : Interval) return Big_Number;

   procedure Extend_Right (Self : in out Interval; New_Right : Big_Number);

   procedure Put_Interval
     (Buffer : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class;
      Value  : Interval);

private

   type Interval is tagged record
      Start, Stop : Big_Number;
   end record;

end Intervals;
