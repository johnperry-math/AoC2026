--  2026 Advent of Code in Ada, day 10: icy expanse

pragma Ada_2022;

with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Containers.Vectors;
with Ada.Text_IO;

procedure Day12 is

   package IO renames Ada.Text_IO;

   Debugging : constant Boolean := False;

   --  ----------------------------------------------------------------------
   --  SECTION essential types
   --  ----------------------------------------------------------------------

   type Big_Number is range -2 ** 2 .. 2 ** 64 - 1;

   Dimension : constant Big_Number := (if Debugging then 5 else 19);

   --  ----------------------------------------------------------------------
   --  SUBSECTION locations and exits from a starting place
   --  ----------------------------------------------------------------------

   type Location is record
      Row, Column : Big_Number;
   end record;

   function "<" (Left, Right : Location) return Boolean
   is (Left.Row < Right.Row
       or else (Left.Row = Right.Row and then Left.Column < Right.Column));

   procedure Put_Location (Current : Location) is
   begin
      IO.Put ("(" & Current.Row'Image & "," & Current.Column'Image & " )");
   end Put_Location;

   type Way_Out is record
      Door     : Location;
      --  location of an exit from the start location
      Distance : Big_Number;
      --  distance to the same
   end record;
   --  for a given start location this records information on an exit
   --  from the chamber

   package Way_Out_Lists is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Way_Out);
   subtype Way_Out_List is Way_Out_Lists.Vector;

   procedure Put_Way_Out_List (Exits : Way_Out_List) is
   begin
      if Exits.Is_Empty then
         IO.Put_Line ("   I'm caught in a trap; there's no way out");
      end if;
      for Each of Exits loop
         IO.Put ("      -> ");
         Put_Location (Each.Door);
         IO.Put_Line (" (" & Each.Distance'Image & " )");
      end loop;
   end Put_Way_Out_List;

   --  ----------------------------------------------------------------------
   --  SUBSECTION paths
   --  ----------------------------------------------------------------------

   package Path_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location,
        Element_Type => Way_Out_List,
        "="          => Way_Out_Lists."=");
   subtype Path_Map is Path_Maps.Map;

   procedure Put_Path_Map (Map : Path_Map) is
   begin
      for Cursor in Map.Iterate loop
         declare
            Start : constant Location := Path_Maps.Key (Cursor);
            Exits : constant Way_Out_List := Path_Maps.Element (Cursor);
         begin
            IO.Put ("   ");
            Put_Location (Start);
            if Exits.Is_Empty then
               IO.Put_Line (" -> X");
            else
               IO.New_Line;
               Put_Way_Out_List (Exits);
            end if;
         end;
      end loop;
   end Put_Path_Map;

   pragma Unreferenced (Put_Path_Map);

   --  ----------------------------------------------------------------------
   --  SUBSECTION rooms
   --  ----------------------------------------------------------------------

   type Recursion is array (1 .. Dimension, 1 .. Dimension) of Character;

   type Room is record
      Expansion : Recursion;
      --  the recursive definition of a room in terms of other rooms
      Path_Data : Path_Map;
      --  a record of paths from one end of a room to another
   end record;

   package Room_Maps is new
     Ada.Containers.Ordered_Maps (Key_Type => Character, Element_Type => Room);
   subtype Room_Map is Room_Maps.Map;

   --  ----------------------------------------------------------------------
   --  SUBSECTION motion
   --  ----------------------------------------------------------------------

   type Direction is (Up, Down, Left, Right);

   subtype Nudge is Big_Number range -1 .. 1;

   type Diff is record
      Drow, Dcol : Nudge;
   end record;

   Offsets : constant array (Direction) of Diff :=
     [Up => (0, -1), Down => (0, 1), Left => (-1, 0), Right => (1, 0)];

   function "+" (Place : Location; Offset : Diff) return Location
   is (Place.Row + Offset.Drow, Place.Column + Offset.Dcol);

   --  ----------------------------------------------------------------------
   --  SECTION I/O and preprocessing
   --  ----------------------------------------------------------------------

   type Feature is (Path, Wall);

   type Maze is array (1 .. Dimension, 1 .. Dimension) of Feature;

   --  ----------------------------------------------------------------------
   --  SUBSECTION identifying paths out of a maze
   --  ----------------------------------------------------------------------

   function Expanded_Exits
     (Start : Location; Chamber : Maze) return Way_Out_List
   is
      Result : Way_Out_List;
      function Valid_Exploration
        (Left : Location; Offset : Diff) return Boolean
      is (Left.Row + Offset.Drow in 1 .. Dimension
          and then Left.Column + Offset.Dcol in 1 .. Dimension);
      function "+" (Left : Location; Offset : Diff) return Location
      is (Left.Row + Offset.Drow, Left.Column + Offset.Dcol);

      type Exploration is record
         Place : Location;
         Steps : Big_Number;
      end record;
      package Explorer_Queue_Interfaces is new
        Ada.Containers.Synchronized_Queue_Interfaces
          (Element_Type => Exploration);
      package Explorer_Queues is new
        Ada.Containers.Unbounded_Synchronized_Queues
          (Queue_Interfaces => Explorer_Queue_Interfaces);
      subtype Explorer_Queue is Explorer_Queues.Queue;
      package Location_Sets is new
        Ada.Containers.Ordered_Sets (Element_Type => Location);
      subtype Location_Set is Location_Sets.Set;

      To_Do   : Explorer_Queue;
      Visited : Location_Set;
      Current : Exploration;
   begin
      To_Do.Enqueue ((Start, 0));
      while Natural (To_Do.Current_Use) > 0 loop
         To_Do.Dequeue (Current);
         if not Visited.Contains (Current.Place) then
            if Current.Place /= Start
              and then
                (Current.Place.Row = 1
                 or else Current.Place.Row = Dimension
                 or else Current.Place.Column = 1
                 or else Current.Place.Column = Dimension)
            then
               Result.Append (Way_Out'(Current.Place, Current.Steps));
            end if;
            Visited.Include (Current.Place);
            for Dir in Direction loop
               if Valid_Exploration (Current.Place, Offsets (Dir)) then
                  declare
                     Next : constant Location := Current.Place + Offsets (Dir);
                  begin
                     if Chamber (Next.Row, Next.Column) = Path
                       and then (not Visited.Contains (Next))
                     then
                        To_Do.Enqueue ((Next, Current.Steps + 1));
                     end if;
                  end;
               end if;
            end loop;
         end if;
      end loop;
      return Result;
   end Expanded_Exits;
   --  performs a breadth-first search of Chamber from the indicated Start
   --  location, returning all discovered exits

   function Expanded_Paths_Through (This_Room : Maze) return Path_Map is
      Result : Path_Map;
   begin
      --  entrances and exits are always at the middle
      Result.Include
        ((1, (Dimension + 1) / 2),
         Expanded_Exits ((1, (Dimension + 1) / 2), This_Room));
      Result.Include
        ((Dimension, (Dimension + 1) / 2),
         Expanded_Exits ((Dimension, (Dimension + 1) / 2), This_Room));
      Result.Include
        (((Dimension + 1) / 2, 1),
         Expanded_Exits (((Dimension + 1) / 2, 1), This_Room));
      Result.Include
        (((Dimension + 1) / 2, Dimension),
         Expanded_Exits (((Dimension + 1) / 2, Dimension), This_Room));
      return Result;
   end Expanded_Paths_Through;
   --  given the maze for a room, this will identify all paths into the maze
   --  and out again. visual inspection of the input reveals that the only
   --  entrances and exits are in the center of the outermost walls, so this
   --  looks for paths from each of those.

   --  ----------------------------------------------------------------------
   --  SUBSECTION reading in the input
   --  ----------------------------------------------------------------------

   function Read_Input (Filename : String) return Room_Map is
      Result : Room_Map;
      Input  : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, Filename);
      while not IO.End_Of_File (Input) loop
         declare
            First_Line : constant String := IO.Get_Line (Input);
            Room_Name  : constant Character := First_Line (7);
            Current    : Maze;
            Expansion  : Recursion;
         begin
            IO.Skip_Line (Input, 1);
            --  get the recursive definition of the room
            for Row in 1 .. Dimension loop
               declare
                  Line : constant String := IO.Get_Line (Input);
               begin
                  for Col in 1 .. Dimension loop
                     Expansion (Row, Col) := Line (Positive (Col));
                  end loop;
               end;
            end loop;
            IO.Skip_Line (Input, 1);
            --  get the Path_Data definition of the room
            for Row in 1 .. Dimension loop
               declare
                  Line : constant String := IO.Get_Line (Input);
               begin
                  for Col in 1 .. Dimension loop
                     Current (Row, Col) :=
                       (if Line (Positive (Col)) = '.' then Path else Wall);
                  end loop;
               end;
            end loop;
            --  convert the Path_Data definition into path information
            declare
               Data : constant Path_Map := Expanded_Paths_Through (Current);
            begin
               Result.Include (Room_Name, (Expansion, Data));
            end;
         end;
         if not IO.End_Of_File (Input) then
            IO.Skip_Line (Input);
         end if;
         if not IO.End_Of_File (Input) then
            IO.Skip_Line (Input);
         end if;
      end loop;
      IO.Close (Input);
      return Result;
   end Read_Input;

   Room_Data : constant Room_Map :=
     Read_Input (if Debugging then "example.txt" else "input.txt");

   --  ----------------------------------------------------------------------
   --  SECTION maze recursion via expansion
   --  ----------------------------------------------------------------------

   function Expand
     (Definition : Recursion;
      Template   : Room_Map;
      Width      : Big_Number := Dimension) return Path_Map
   is
      Result : Path_Map;
   begin
      for Row in 1 .. Dimension loop
         for Col in 1 .. Dimension loop
            --  go through each cell
            declare
               --  take the cell's path information
               Room_Paths : constant Path_Map :=
                 Template (Definition (Row, Col)).Path_Data;
               Exits      : Way_Out_List;
               Row_Offset : constant Big_Number := (Row - 1) * Width;
               Col_Offset : constant Big_Number := (Col - 1) * Width;
               Start      : Location;
            begin
               --  for each path, relocate and rescale to
               --  the new position and dimension
               for Cursor in Room_Paths.Iterate loop
                  declare
                     Old_Start : constant Location := Path_Maps.Key (Cursor);
                     Old_Exits : constant Way_Out_List :=
                       Path_Maps.Element (Cursor);
                  begin
                     Start :=
                       (Row_Offset + Old_Start.Row,
                        Col_Offset + Old_Start.Column);
                     Exits.Clear;
                     for Room_Exit of Old_Exits loop
                        --  notice that distance remains constant;
                        --  we're relocating the maze inside a larger one,
                        --  not rescaling it
                        Exits.Append
                          (Way_Out'
                             ((Row_Offset + Room_Exit.Door.Row,
                               Col_Offset + Room_Exit.Door.Column),
                              Room_Exit.Distance));
                     end loop;
                     Result.Include (Start, Exits);
                  end;
               end loop;
            end;
         end loop;
      end loop;
      return Result;
   end Expand;
   --  expands recursive Definition of a room (i.e., in terms of other rooms)
   --  into a new path map using a Template of rooms' paths at lower level

   function Routes_From
     (Start : Location; Maze : Path_Map; Width : Big_Number)
      return Way_Out_List
   is
      Result        : Way_Out_List;
      type Exploration is record
         Last     : Location;
         Distance : Big_Number;
      end record;
      package Explorer_Queue_Interfaces is new
        Ada.Containers.Synchronized_Queue_Interfaces
          (Element_Type => Exploration);
      package Explorer_Queues is new
        Ada.Containers.Unbounded_Synchronized_Queues
          (Queue_Interfaces => Explorer_Queue_Interfaces);
      subtype Explorer_Queue is Explorer_Queues.Queue;
      package Location_Sets is new
        Ada.Containers.Ordered_Sets (Element_Type => Location);
      subtype Location_Set is Location_Sets.Set;
      To_Do         : Explorer_Queue;
      Visited       : Location_Set;
      Current, Next : Exploration;

      procedure Enqueue_Neighbors
        (Position : Way_Out;
         Current  : Exploration;
         To_Do    : in out Explorer_Queue) is
      begin
         for Offset of Offsets loop
            if Maze.Contains (Position.Door + Offset) then
               Next :=
                 (Position.Door + Offset,
                  Current.Distance + Position.Distance + 1);
               To_Do.Enqueue (Next);
               exit;
            end if;
         end loop;
      end Enqueue_Neighbors;
      --  enqueues all vaild neighbors of a position

   begin
      Current := (Start, 0);
      for Each of Maze (Start) loop
         Enqueue_Neighbors (Each, Current, To_Do);
      end loop;
      Visited.Include (Start);
      while Natural (To_Do.Current_Use) > 0 loop
         To_Do.Dequeue (Current);
         if not Visited.Contains (Current.Last) then
            for Each of
              Maze (Current.Last)
              when not Visited.Contains (Each.Door)
            loop
               if Each.Door.Row = 1
                 or else Each.Door.Row = Width
                 or else Each.Door.Column = 1
                 or else Each.Door.Column = Width
               then
                  Result.Append
                    (Way_Out'(Each.Door, Current.Distance + Each.Distance));
               elsif not Visited.Contains (Each.Door) then
                  Enqueue_Neighbors (Each, Current, To_Do);
               end if;
            end loop;
         end if;
      end loop;
      return Result;
   end Routes_From;
   --  finds all paths through Maze from Start (which should be on one edge)
   --  to any other edge

   function All_Routes_Through
     (This_Maze : Path_Map; Width : Big_Number) return Path_Map
   is
      Result : Path_Map;
      Starts : constant array (1 .. 4) of Location :=
        [(1, (Width + 1) / 2),
         (Width, (Width + 1) / 2),
         ((Width + 1) / 2, 1),
         ((Width + 1) / 2, Width)];
   begin
      for Start of Starts loop
         Result.Include (Start, Routes_From (Start, This_Maze, Width));
      end loop;
      return Result;
   end All_Routes_Through;
   --  identifies all paths that start at the middle of an edge and end
   --  on another edge

   function Iterated_Paths_Through (Map : Room_Map) return Big_Number is
      Keys              : array (1 .. Positive (Map.Length)) of Character;
      Ith               : Positive := 1;
      Current, Temp     : Room_Map;
      Expanded_Template : Path_Map;
      Paths             : Path_Map;
      Width             : Big_Number := Dimension;
   begin
      for Cursor in Map.Iterate loop
         Keys (Ith) := Room_Maps.Key (Cursor);
         Ith := @ + 1;
      end loop;
      --  first (lowest-level) expansion
      Width := @ * Dimension;
      for Key of Keys loop
         Expanded_Template := Expand (Map (Key).Expansion, Map);
         Paths := All_Routes_Through (Expanded_Template, Width);
         Current.Include (Key, (Map (Key).Expansion, Paths));
      end loop;
      --  loop through next 8 recursions
      for Ith in 1 .. 8 loop
         Width := @ * Dimension;
         IO.Put_Line ("Expanded to width" & Width'Image);
         Temp.Clear;
         for Key of Keys loop
            Expanded_Template :=
              Expand (Current (Key).Expansion, Current, Width / Dimension);
            Paths := All_Routes_Through (Expanded_Template, Width);
            Temp.Include (Key, (Current (Key).Expansion, Paths));
         end loop;
         Current := Temp;
      end loop;
      --  i kind of luck out here that there seems to be only one path
      --  through T, or else that the one from left to right has
      --  the smallest distance of all of them... might not be true in general
      declare
         Result : Big_Number := Big_Number'Last;
      begin
         for Cursor in Current ('T').Path_Data.Iterate loop
            for Each of Path_Maps.Element (Cursor) loop
               Result := Big_Number'Min (Result, Each.Distance);
            end loop;
         end loop;
         return Result;
      end;
   end Iterated_Paths_Through;
   --  performs the bottom-most template expansion of every room,
   --  then expands it recursively, identifying paths as it goes,
   --  finally returning the shortest path through the final `T`,
   --  which apparently is the same as the shortest path that starts
   --  on the left edge and ends on the right

begin
   IO.Put_Line (Iterated_Paths_Through (Room_Data)'Image);
end Day12;
