pragma Ada_2022;

package Tiles_And_Channels is

   type Tile is
     (Obstruction,
      Damaged,
      Above_Left,
      Above_Right,
      Below_Left,
      Below_Right,
      Horizontal,
      Vertical);

   subtype Desirable_Tile is Tile range Above_Left .. Vertical;
   --  the only tiles that carry current, and which
   --  we actually print for the board

   Representation : constant array (Tile) of Character :=
     [Obstruction => '#',
      Damaged     => '.',
      Vertical    => '|',
      Horizontal  => '-',
      Below_Right => 'F',
      Below_Left  => '7',
      Above_Left  => 'J',
      Above_Right => 'L'];
   --  correspond to the representations given in the puzzle;
   --  very useful for debugging

   type Tile_Price is range 0 .. 2 ** 64 - 1;
   --  probably doesn't have to be this big, but Natural didn't cut it

   function Price
     (Current_Tile : Tile; Row_Offset, Col_Offset : Natural) return Tile_Price;
   --  returns the price of a tile with the given offsets from the top left tile

   subtype Diff is Integer range -1 .. 1;
   --  moving from one tile to the next

   type Offset is record
      DRow, DCol : Diff;
   end record;
   --  @field DRow row delta / change in row
   --  @field DCol column delta / change in column

   type Direction is (Above, Below, Left, Right);
   --  directions that current can flow

   Opposite : constant array (Direction) of Direction :=
     [Above => Below, Below => Above, Left => Right, Right => Left];
   --  convenience constant to obtain the opposite of a direction

   Dir_Offset : constant array (Direction) of Offset :=
     [Above => (-1, 0), Below => (1, 0), Left => (0, -1), Right => (0, 1)];
   --  convenience constant for the offsets corresponding to each Direction

   type Channel is array (1 .. 2) of Direction;
   --  a tile channels current in two directions

   Tile_Channels : constant array (Desirable_Tile) of Channel :=
     [Vertical    => [Above, Below],
      Horizontal  => [Left, Right],
      Above_Left  => [Above, Left],
      Above_Right => [Above, Right],
      Below_Left  => [Below, Left],
      Below_Right => [Below, Right]];
   --  convenience constant for the two directions that
   --  the index tile carries current

end Tiles_And_Channels;
