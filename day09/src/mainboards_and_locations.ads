pragma Ada_2022;

with Ada.Containers.Indefinite_Ordered_Sets;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Text_IO;

with Tiles_And_Channels; use Tiles_And_Channels;

package Mainboards_And_Locations is

   package IO renames Ada.Text_IO;

   --  ----------------------------------------------------------------------
   --  SECTION mainboards
   --  ----------------------------------------------------------------------

   type Mainboard is array (Positive range <>, Positive range <>) of Tile
   with Default_Component_Value => Obstruction;

   function "<" (Left, Right : Mainboard) return Boolean;

   package Mainboard_Sets is new
     Ada.Containers.Indefinite_Ordered_Sets (Element_Type => Mainboard);
   subtype Mainboard_Set is Mainboard_Sets.Set;

   subtype Puzzle_Mainboard is Mainboard (1 .. 140, 1 .. 140);

   Invalid_Input : exception;

   function Read_Input (Filename : String) return Mainboard;

   procedure Put_Board (Board : Mainboard);

   function Price (Board : Mainboard) return Tile_Price;
   --  returns the price information for the entire board

   function Is_On_Board (Board : Mainboard; Row, Col : Natural) return Boolean;
   --  True iff the position at row Row and column Col lies within Board

   function Is_On_Board
     (Board : Mainboard; Row, Col : Natural; Dir : Direction) return Boolean;
   --  True iff the position one step in direction Dir
   --  from row Row and column Col lies within Board

   function Position_Obstructed
     (Board : Mainboard; Row, Col : Positive; Dir : Direction) return Boolean;
   --  True iff the tile one step in direction Dir
   --  from row Row and column Col is on the board and is an Obstruction
   --
   --  note the logic: if the calculated position is off the board,
   --  then the position is not obstructed

   function Count_All_Damage (Board : Mainboard) return Natural;
   --  counts all damaged tiles on the boaard

   function Count_Local_Damage
     (Board : Mainboard; Row, Col : Positive) return Natural;
   --  counts all damaged tiles connected to row Row and column Col

   Invalid_Start : exception;
   --  used when trying to start at an undamaged tile

   function Board_Bounds_Differ (Left, Right : Mainboard) return Boolean;
   --  True iff the bounds of Left and Right differ

   --  ----------------------------------------------------------------------
   --  SECTION locations
   --  ----------------------------------------------------------------------

   type Location is record
      Row, Col : Positive;
   end record;

   function "<" (Left, Right : Location) return Boolean
   is (Left.Row < Right.Row
       or else (Left.Row = Right.Row and then Left.Col < Right.Col));

   package Location_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Location);
   subtype Location_Set is Location_Sets.Set;

   package Location_Queue_Interfaces is new
     Ada.Containers.Synchronized_Queue_Interfaces (Element_Type => Location);
   package Location_Queues is new
     Ada.Containers.Unbounded_Synchronized_Queues
       (Queue_Interfaces => Location_Queue_Interfaces);
   subtype Location_Queue is Location_Queues.Queue;

   package Location_To_Replacements_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location,
        Element_Type => Mainboard_Set,
        "="          => Mainboard_Sets."=");
   subtype Location_To_Replacements_Map is Location_To_Replacements_Maps.Map;

   --  ----------------------------------------------------------------------
   --  SECTION examples (used for testing)
   --  ----------------------------------------------------------------------

   Medium_Example : constant Mainboard (1 .. 6, 1 .. 6) :=
     [[4 => Obstruction, others => Damaged],
      [others => Damaged],
      [1 | 5 => Below_Right, others => Damaged],
      [1 => Above_Right, 4 => Below_Left, others => Damaged],
      [others => Damaged],
      [4 => Obstruction, others => Damaged]];

   Larger_Example : constant Mainboard (1 .. 10, 1 .. 10) :=
     [[others => Damaged],
      [2 | 7 => Vertical, 4 => Below_Right, others => Damaged],
      [3 => Vertical, 8 => Horizontal, others => Damaged],
      [4      => Above_Right,
       6      => Below_Right,
       7      => Horizontal,
       10     => Above_Left,
       others => Damaged],
      [1 => Above_Right, 5 => Obstruction, 9 => Horizontal, others => Damaged],
      [6 => Horizontal, 10 => Vertical, others => Damaged],
      [3      => Below_Left,
       4      => Obstruction,
       5      => Above_Right,
       8      => Vertical,
       others => Damaged],
      [1 => Vertical, others => Damaged],
      [3 | 4 => Vertical, 7 | 9 => Horizontal, others => Damaged],
      [others => Damaged]];

end Mainboards_And_Locations;
