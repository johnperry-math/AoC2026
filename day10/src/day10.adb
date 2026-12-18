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

   function "-" (Left, Right : Location) return Natural
   is (abs (Left.Row - Right.Row) + abs (Left.Col - Right.Col));

   function "<" (Left, Right : Location) return Boolean
   is (Left.Row < Right.Row
       or else (Left.Row = Right.Row and then Left.Col < Right.Col));

   procedure Put_Location (Position : Location) is
   begin
      IO.Put ("(" & Position.Row'Image & "," & Position.Col'Image & " )");
   end Put_Location;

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

   package Coordinated_Robot_Sets is new
     Ada.Containers.Ordered_Sets (Element_Type => Coordinated_Robots);
   subtype Coordinated_Robot_Set is Coordinated_Robot_Sets.Set;

   package Natural_To_Coord_Robot_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Natural,
        Element_Type => Coordinated_Robot_Set,
        "="          => Coordinated_Robot_Sets."=");
   subtype Natural_To_Coord_Robot_Map is Natural_To_Coord_Robot_Maps.Map;

   package Location_List_To_Natural_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location_List,
        Element_Type => Natural);
   subtype Location_List_To_Natural_Map is Location_List_To_Natural_Maps.Map;

   package Location_List_Lists is new
     Ada.Containers.Vectors
       (Index_Type   => Positive,
        Element_Type => Location_List,
        "="          => Location_Lists."=");
   subtype Location_List_List is Location_List_Lists.Vector;

   package Location_To_Natural_Maps is new
     Ada.Containers.Ordered_Maps
       (Key_Type     => Location,
        Element_Type => Natural);
   subtype Location_To_Natural_Map is Location_To_Natural_Maps.Map;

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

   Shelters : Location_List;

   procedure Record_Shelters (Region_Num : Positive) is
      Maze : constant Region := Puzzle_Regions (Region_Num);
      Row  : constant Positive := Maze'Last (1) - 1;
   begin
      for Col in Maze'Range (2) loop
         if Puzzle_Regions (Region_Num) (Row, Col) = Shelter then
            Shelters.Append (Location'(Row, Col));
            IO.Put_Line ("Shelter at" & Row'Image & Col'Image);
         end if;
      end loop;
   end Record_Shelters;

   function Estimate_Goal
     (Position : Location; Region_Num : Positive) return Natural
   is
      To_Do   : Robot_Queue;
      Visited : State_Set;
   begin
      To_Do.Enqueue ((Position, 0));
      Visited.Insert (Position, 0);
      Search_This_Robot : while Natural (To_Do.Current_Use) > 0 loop
         declare
            State : Robot;
         begin
            To_Do.Dequeue (State);
            if Reached_Destination
                 (State.Position, Puzzle_Regions (Region_Num))
            then
               return State.Steps;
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
      raise Failed_To_Find_Solution;
   end Estimate_Goal;

   function Find_Shortest_Distances
     (Region_Num : Positive) return Location_To_Natural_Map
   is
      Result : Location_To_Natural_Map;
      Maze   : Region := Puzzle_Regions (Region_Num);
   begin
      for Row in Maze'Range (1) loop
         for Col in Maze'Range (2) loop
            if Maze (Row, Col) = Path then
               Result.Insert
                 ((Row, Col), Estimate_Goal ((Row, Col), Region_Num));
            elsif Maze (Row, Col) = Shelter then
               Result.Insert ((Row, Col), 0);
            else
               --  pretty sure this will never happen
               Result.Insert ((Row, Col), Natural'Last);
            end if;
         end loop;
      end loop;
      return Result;
   end Find_Shortest_Distances;

   function Estimate_Goal
     (Positions : Location_List; Region_Num : Positive) return Natural
   is
      Result : Natural := 0;
   begin
      for Ith in Positions.First_Index .. Positions.Last_Index loop
         Result :=
           Natural'Max
             (Result,
              Estimate_Goal
                (Initial_Positions (Region_Num) (Ith).Position, Region_Num));
      end loop;
      return Result;
   end Estimate_Goal;

   function Instructions_To_Shelter_Coordinated
     (Region_Num : Positive) return Big_Number
   is
      Current      : Coordinated_Robots;
      To_Do        : Natural_To_Coord_Robot_Map;
      Current_Goal : Natural;
      Maze         : constant Region := Puzzle_Regions (Region_Num);
      F_Score      : Location_List_To_Natural_Map := [];
      G_Score      : Location_List_To_Natural_Map := [];
      Heuristic    : Location_To_Natural_Map :=
        Find_Shortest_Distances (Region_Num);
      function Longest_Shortest_Distance
        (Positions : Location_List) return Natural
      is
         Result : Natural := 0;
      begin
         for Position of Positions loop
            Result := Natural'Max (Result, Heuristic (Position));
         end loop;
         return Result;
      end Longest_Shortest_Distance;
   begin

      Record_Shelters (Region_Num);

      Current.Steps := 0;
      for Bot of Initial_Positions (Region_Num) loop
         Current.Positions.Append (Bot.Position);
      end loop;
      Current_Goal := Longest_Shortest_Distance (Current.Positions);
      To_Do.Insert (Current_Goal, [Current]);

      G_Score.Insert (Current.Positions, 0);

      F_Score.Insert
        (Current.Positions, Longest_Shortest_Distance (Current.Positions));

      while not To_Do.Is_Empty loop

         while not To_Do.Contains (Current_Goal) loop
            Current_Goal := @ + 1;
            IO.Put_Line ("Moving to goal" & Current_Goal'Image);
         end loop;
         Current := To_Do (Current_Goal).Last_Element;

         if Reached_Destination (Current.Positions, Maze) then
            return Big_Number (Current.Steps);
         end if;

         To_Do (Current_Goal).Delete_Last;
         if To_Do (Current_Goal).Is_Empty then
            To_Do.Delete (Current_Goal);
         end if;

         declare
            Options      : constant Location_List_List :=
              Coordinated_Robot_Options (Current.Positions, Maze);
            New_Robots   : Coordinated_Robots;
            This_F_Score : Natural;
            Debugging    : Boolean := False;
            This_G_Score : Natural;
         begin
            for Option of Options loop
               This_G_Score := G_Score (Current.Positions) + 1;
               if not G_Score.Contains (Option)
                 or else G_Score (Option) > This_G_Score
               then
                  if G_Score.Contains (Option) then
                     G_Score.Replace (Option, This_G_Score);
                  else
                     G_Score.Insert (Option, This_G_Score);
                  end if;
                  This_F_Score :=
                    This_G_Score + Longest_Shortest_Distance (Option);
                  if F_Score.Contains (Option) then
                     F_Score.Replace (Option, This_F_Score);
                  else
                     F_Score.Insert (Option, This_F_Score);
                  end if;
                  if Debugging then
                     IO.Put_Line (This_F_Score'Image);
                  end if;
                  New_Robots := (Current.Steps + 1, Option);
                  if To_Do.Contains (This_F_Score) then
                     To_Do (This_F_Score).Include (New_Robots);
                  else
                     To_Do.Insert
                       (This_F_Score, Coordinated_Robot_Set'[New_Robots]);
                  end if;
               end if;
            end loop;
         end;
      end loop;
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
   IO.Put_Line ("Product of instruction lengths is" & Part_1'Image);
   IO.Put_Line ("Broadcast version is" & Part_2'Image);
end Day10;
