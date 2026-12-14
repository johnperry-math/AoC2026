pragma Ada_2022;

package body Tiles_And_Channels is

   function Price
     (Current_Tile : Tile; Row_Offset, Col_Offset : Natural) return Tile_Price
   is ((declare
          Position_Factor : constant Tile_Price :=
            1 + Tile_Price (Row_Offset) + 1_000 * Tile_Price (Col_Offset);
        begin
          (case Current_Tile is
             when Vertical              => Position_Factor * 2,

             when Horizontal            => Position_Factor * 3,

             when Below_Right           => Position_Factor * 5,

             when Below_Left            => Position_Factor * 7,

             when Above_Right           => Position_Factor * 11,

             when Above_Left            => Position_Factor * 13,

             when Obstruction | Damaged => 0)));

end Tiles_And_Channels;
