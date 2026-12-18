pragma Ada_2022;

with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Ada.Containers.Synchronized_Queue_Interfaces;
with Ada.Containers.Unbounded_Synchronized_Queues;
with Ada.Containers.Vectors;
with Ada.Text_IO;

procedure Day10 is

   package IO renames Ada.Text_IO;

   type Direction is (Up, Down, Left, Right);

   subtype Diff is Integer range -1 .. 1;

   type Offset is record
      DRow, DCol : Diff;
   end record;

   Dir_Offsets : constant array (Direction) of Offset :=
     [Up => (-1, 0), Down => (1, 0), Left => (0, -1), Right => (0, 1)];

   type Feature is (Path, Crystal, Shelter);

   type Region is array (Positive range <>, Positive range <>) of Feature;

   package Region_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Region);
   subtype Region_List is Region_Lists.Vector;

   Puzzle_Regions : Region_List;

   type Location is record
      Row, Col : Positive;
   end record;

   function "+" (Position : Location; Displacement : Offset) return Location
   is (Position.Row + Displacement.DRow, Position.Col + Displacement.DCol);

   function "<" (Left, Right : Location) return Boolean
   is (Left.Row < Right.Row
       or else (Left.Row = Right.Row and then Left.Col < Right.Col));

   package Location_Lists is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Location);
   subtype Location_List is Location_Lists.Vector;

   function "<" (Left, Right : Location_List) return Boolean is
      use all type Ada.Containers.Count_Type;
   begin
      if Left.Length < Right.Length then
         return True;
      elsif Left.Length > Right.Length then
         return False;
      end if;
      for Ith in Left.First_Index .. Left.Last_Index loop
         if Left (Ith) < Right (Ith) then
            return True;
         elsif Right (Ith) < Left (Ith) then
            return False;
         end if;
      end loop;
      return False;
   end "<";

   type Robot is record
      Position : Location;
      Steps    : Natural;
   end record;

   function "<" (Left, Right : Robot) return Boolean is
   begin
      if Left.Steps < Right.Steps then
         return True;
      elsif Left.Steps > Right.Steps then
         return False;
      end if;
      return Left.Position < Right.Position;
   end "<";

   procedure Put_Robot (Rob : Robot) is
   begin
      IO.Put
        ("{"
         & Rob.Position.Row'Image
         & Rob.Position.Col'Image
         & Rob.Steps'Image
         & " }");
   end Put_Robot;

   package Robot_Lists is new
     Ada.Containers.Vectors (Index_Type => Positive, Element_Type => Robot);
   subtype Robot_List is Robot_Lists.Vector;

   procedure Put_Robots (List : Robot_List) is
   begin
      for Item of List loop
         Put_Robot (Item);
         IO.Put (" ");
      end loop;
   end Put_Robots;

   function "=" (Left, Right : Robot_List) return Boolean
   is (Natural (Left.Length) = Natural (Right.Length)
       and then
         (for all Ith in Left.First_Index .. Left.Last_Index =>
            Left (Ith).Position = Right (Ith).Position));

   function "<" (Left, Right : Robot_List) return Boolean is
      use all type Ada.Containers.Count_Type;
   begin
      if Left.Length < Right.Length then
         return True;
      elsif Left.Length > Right.Length then
         return False;
      end if;
      for Ith in Left.First_Index .. Left.Last_Index loop
         if Left (Ith) < Right (Ith) then
            return True;
         elsif Right (Ith) < Left (Ith) then
            return False;
         end if;
      end loop;
      return False;
   end "<";

   package Robot_List_Lists is new
     Ada.Containers.Indefinite_Vectors
       (Index_Type   => Positive,
        Element_Type => Robot_List);
   subtype Robot_List_List is Robot_List_Lists.Vector;

   Initial_Positions : Robot_List_List;

   Invalid_Feature : exception;

   procedure Setup_Next_Region (Input : IO.File_Type) is
      Width, Height : Positive := 1;
      package Line_Lists is new
        Ada.Containers.Indefinite_Vectors
          (Index_Type   => Positive,
           Element_Type => String);
      subtype Line_List is Line_Lists.Vector;
      Lines         : Line_List;
   begin
      This_Maze : while not IO.End_Of_File (Input) loop
         declare
            Line : constant String := IO.Get_Line (Input);
         begin
            if Line'Length = 0 then
               exit This_Maze;
            end if;
            Lines.Append (Line);
            Height := @ + 1;
            Width := Line'Length;
         end;
      end loop This_Maze;
      Height := @ - 1;
      declare
         Maze   : Region (1 .. Height, 1 .. Width);
         Robots : Robot_List;
      begin
         for Row in 1 .. Height loop
            for Col in 1 .. Width loop
               case Lines (Row) (Col) is
                  when '#'    =>
                     Maze (Row, Col) := Crystal;

                  when '.'    =>
                     Maze (Row, Col) := Path;

                  when 'S'    =>
                     Maze (Row, Col) := Shelter;

                  when '@'    =>
                     Robots.Append (Robot'(Location'(Row, Col), 0));
                     Maze (Row, Col) := Path;

                  when others =>
                     raise Invalid_Feature
                       with
                         [1 => Lines (Row) (Col)]
                         & " at"
                         & Row'Image
                         & Col'Image;

               end case;
            end loop;
         end loop;
         Puzzle_Regions.Append (Maze);
         Initial_Positions.Append (Robots);
      end;
   end Setup_Next_Region;

   procedure Setup_Regions (Filename : String) is
      Input : IO.File_Type;
   begin
      IO.Open (Input, IO.In_File, Filename);
      while not IO.End_Of_File (Input) loop
         Setup_Next_Region (Input);
      end loop;
      IO.Close (Input);
   end Setup_Regions;

   procedure Put_Region (Maze : Region; Robots : Robot_List) is
   begin
      for Row in Maze'Range (1) loop
         for Col in Maze'Range (2) loop
            if (for some Rob of Robots =>
                  Rob.Position.Row = Row and then Rob.Position.Col = Col)
            then
               IO.Put ('@');
            else
               IO.Put
                 (case Maze (Row, Col) is
                    when Shelter => 'S',
                    when Path    => '.',
                    when Crystal => '#');
            end if;
         end loop;
         IO.New_Line;
      end loop;
   end Put_Region;

   package Robot_Queue_Interfaces is new
     Ada.Containers.Synchronized_Queue_Interfaces (Element_Type => Robot);
   package Robot_Queues is new
     Ada.Containers.Unbounded_Synchronized_Queues
       (Queue_Interfaces => Robot_Queue_Interfaces);
   subtype Robot_Queue is Robot_Queues.Queue;
   package Robot_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Robot);
   package Location_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location,
        Element_Type => Natural);
   subtype State_Set is Location_Maps.Map;

   function Valid_Position (Position : Location; Maze : Region) return Boolean
   is (Maze (Position.Row, Position.Col) /= Crystal);

   function Reached_Destination
     (Position : Location; Maze : Region) return Boolean
   is (Maze (Position.Row, Position.Col) = Shelter);

   function Reached_Destination
     (Positions : Location_List; Maze : Region) return Boolean
   is (for all Position of Positions => Reached_Destination (Position, Maze));

   Debugging_Error : exception;

   function Robot_Locations
     (Curr_Robot : Robot; Maze : Region) return Location_List
   is
      Next_Position : Location;
      Result        : Location_List;
   begin
      for Dir in Direction loop
         Next_Position := Curr_Robot.Position + Dir_Offsets (Dir);
         if Valid_Position (Next_Position, Maze) then
            Result.Append (Next_Position);
         end if;
      end loop;
      return Result;
   end Robot_Locations;

   function Score (State : Robot_List) return Natural is
      Result : Natural := 0;
   begin
      for Rob of State loop
         Result := @ + Rob.Steps;
      end loop;
      return Result;
   end Score;

   function Instructions_To_Shelter (Region_Num : Positive) return Positive is
      Result : Natural := 0;
   begin
      for Ith in
        Initial_Positions (Region_Num).First_Index
        .. Initial_Positions (Region_Num).Last_Index
      loop
         declare
            To_Do   : Robot_Queue;
            Visited : State_Set;
         begin
            To_Do.Enqueue (Initial_Positions (Region_Num) (Ith));
            Visited.Insert (Initial_Positions (Region_Num) (Ith).Position, 0);
            Search_This_Robot : while Natural (To_Do.Current_Use) > 0 loop
               declare
                  State : Robot;
               begin
                  To_Do.Dequeue (State);
                  if Reached_Destination
                       (State.Position, Puzzle_Regions (Region_Num))
                  then
                     Result := @ + State.Steps;
                     exit Search_This_Robot;
                  end if;
                  declare
                     Options : constant Location_List :=
                       Robot_Locations (State, Puzzle_Regions (Region_Num));
                  begin
                     for Option of Options loop
                        if not Visited.Contains (Option)
                          or else Visited (Option) > State.Steps + 1
                        then
                           To_Do.Enqueue ((Option, State.Steps + 1));
                           Visited.Include (Option, State.Steps + 1);
                        end if;
                     end loop;
                  end;
               end;
            end loop Search_This_Robot;
         end;
      end loop;
      return Result;
   end Instructions_To_Shelter;

   type Big_Number is range 0 .. 2 ** 64 - 1;

   function Part_1 return Big_Number is
      Result : Big_Number := 1;
   begin
      for Ith in 1 .. Puzzle_Regions.Last_Index loop
         Result := @ * Big_Number (Instructions_To_Shelter (Ith));
         IO.Put_Line ("Current result:" & Result'Image);
      end loop;
      return Result;
   end Part_1;

   type Coordinated_Robots is record
      Steps     : Natural;
      Positions : Location_List;
   end record;

   procedure Put_Coord_Robots (Value : Coordinated_Robots) is
   begin
      for Pos of Value.Positions loop
         IO.Put ("{");
         IO.Put (Pos.Row'Image);
         IO.Put (Pos.Col'Image);
         IO.Put (" }");
      end loop;
      IO.Put ("(" & Value.Steps'Image & " )");
   end Put_Coord_Robots;

   function "<" (Left, Right : Coordinated_Robots) return Boolean is
   begin
      if Left.Steps < Right.Steps then
         return True;
      elsif Left.Steps > Right.Steps then
         return False;
      end if;
      for Ith in Left.Positions.First_Index .. Left.Positions.Last_Index loop
         if Left.Positions (Ith) < Right.Positions (Ith) then
            return True;
         elsif Right.Positions (Ith) < Left.Positions (Ith) then
            return False;
         end if;
      end loop;
      return False;
   end "<";

   package Robot_Coord_Queue_Interfaces is new
     Ada.Containers.Synchronized_Queue_Interfaces
       (Element_Type => Coordinated_Robots);
   package Robot_Coord_Queues is new
     Ada.Containers.Unbounded_Synchronized_Queues
       (Queue_Interfaces => Robot_Coord_Queue_Interfaces);
   subtype Robot_Coord_Queue is Robot_Coord_Queues.Queue;
   package Robot_Coord_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location_List,
        Element_Type => Natural);
   subtype Robot_Coord_Map is Robot_Coord_Maps.Map;
   package Location_List_Lists is new
     Ada.Containers.Vectors
       (Index_Type   => Positive,
        Element_Type => Location_List,
        "="          => Location_Lists."=");
   subtype Location_List_List is Location_List_Lists.Vector;

   function Coordinated_Robot_Options
     (Positions : Location_List; Maze : Region) return Location_List_List
   is
      Result : Location_List_List;
      use all type Location_List;
   begin
      for Dir in Direction loop
         declare
            Next      : Location_List;
            Maybe_Pos : Location;
         begin
            for Pos of Positions loop
               Maybe_Pos := Pos + Dir_Offsets (Dir);
               if Valid_Position (Maybe_Pos, Maze) then
                  Next.Append (Maybe_Pos);
               else
                  Next.Append (Pos);
               end if;
            end loop;
            if Next /= Positions then
               Result.Append (Next);
            end if;
         end;
      end loop;
      return Result;
   end Coordinated_Robot_Options;

   Failed_To_Find_Solution : exception;

   function Instructions_To_Shelter_Coordinated
     (Region_Num : Positive) return Big_Number
   is
      Current : Coordinated_Robots;
      To_Do   : Robot_Coord_Queue;
      Visited : Robot_Coord_Map;
   begin
      Current.Steps := 0;
      for Rob of Initial_Positions (Region_Num) loop
         Current.Positions.Append (Rob.Position);
      end loop;
      To_Do.Enqueue (Current);
      Visited.Insert (Current.Positions, 0);
      Search_This_Region : while Natural (To_Do.Current_Use) > 0 loop
         declare
            Options : Location_List_List;
         begin
            To_Do.Dequeue (Current);
            IO.Put ("Visiting ");
            Put_Coord_Robots (Current);
            IO.New_Line;
            if Reached_Destination
                 (Current.Positions, Puzzle_Regions (Region_Num))
            then
               return Big_Number (Current.Steps);
            end if;
            Options :=
              Coordinated_Robot_Options
                (Current.Positions, Puzzle_Regions (Region_Num));
            for Option of Options loop
               if not Visited.Contains (Option)
                 or else Visited (Option) > Current.Steps + 1
               then
                  To_Do.Enqueue ((Current.Steps + 1, Option));
                  Visited.Include (Option, Current.Steps + 1);
               end if;
            end loop;
         end;
      end loop Search_This_Region;
      raise Failed_To_Find_Solution;
   end Instructions_To_Shelter_Coordinated;

   function Part_2 return Big_Number is
      Result : Big_Number := 1;
   begin
      for Ith in 1 .. Puzzle_Regions.Last_Index loop
         Result := @ * Instructions_To_Shelter_Coordinated (Ith);
         IO.Put_Line ("Current result:" & Result'Image);
      end loop;
      return Result;
   end Part_2;

begin
   Setup_Regions ("input.txt");
   --  IO.Put_Line ("Product of instruction lengths is" & Part_1'Image);
   IO.Put_Line ("Broadcast version is" & Part_2'Image);
end Day10;
