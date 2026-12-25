--  ----------------------------------------------------------------------
--  PACKAGE intervals
--  ----------------------------------------------------------------------

pragma Ada_2022;

with Ada.Strings.Text_Buffers;

--  essential types and utilties for intervals

package Intervals is

   type Big_Number is range -2 ** 64 .. 2 ** 64 - 1;

   type Interval is tagged private with Put_Image => Put_Interval;

   function New_Interval (First, Second : Big_Number) return Interval;
   --  creates a new interval from First and Second, without assuming that
   --  First < Second; that is, Result.Left might not be the same as First,
   --  but you can count on Result.Left < Result.Right

   function Left (Self : Interval) return Big_Number;
   --  smallest value of the interval

   function Right (Self : Interval) return Big_Number;
   --  largest value of the interval

   function Length (Self : Interval) return Big_Number;
   --  interval length; i.e., Self.Right - Self.Left + 1

   procedure Extend_Right (Self : in out Interval; New_Right : Big_Number);
   --  extends to the right so that Self.Right will have the value New_Right

   procedure Put_Interval
     (Buffer : in out Ada.Strings.Text_Buffers.Root_Buffer_Type'Class;
      Value  : Interval);

private

   type Interval is tagged record
      Start, Stop : Big_Number;
   end record;

end Intervals;
