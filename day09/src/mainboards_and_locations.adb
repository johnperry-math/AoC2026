pragma Ada_2022;

package body Mainboards_And_Locations is

   function "<" (Left, Right : Mainboard) return Boolean is
      Left_Dimension  : constant Positive := Left'Length (1) * Left'Length (2);
      Right_Dimension : constant Positive :=
        Right'Length (1) * Right'Length (2);
   begin
      if Left_Dimension < Right_Dimension then
         return True;
      elsif Left_Dimension > Right_Dimension then
         return False;
      end if;
      if Left'Length (1) < Right'Length (1) then
         return True;
      elsif Left'Length (1) > Right'Length (1) then
         return False;
      end if;
      --  rows and dimensions are equal, forcing columns to be equal
      for Row in Left'Range (1) loop
         for Col in Left'Range (2) loop
            if Left (Row, Col) < Right (Row, Col) then
               return True;
            elsif Left (Row, Col) > Right (Row, Col) then
               return False;
            end if;
         end loop;
      end loop;
      --  they must be equal
      return False;
   end "<";

   function Read_Input (Filename : String) return Mainboard is
      Input : IO.File_Type;
   begin
      declare
         Rows, Cols : Natural := 0;
      begin
         IO.Open (Input, IO.In_File, Filename);
         while not IO.End_Of_File (Input) loop
            declare
               Line : constant String := IO.Get_Line (Input);
            begin
               Cols := Line'Length;
               Rows := @ + 1;
            end;
         end loop;
         IO.Close (Input);
         declare
            Result : Mainboard (1 .. Rows, 1 .. Cols);
         begin
            IO.Open (Input, IO.In_File, Filename);
            for Row in Result'Range (1) loop
               declare
                  Line : constant String := IO.Get_Line (Input);
               begin
                  for Col in Result'Range (2) loop
                     Result (Row, Col) :=
                       (case Line (Col) is
                          when 'J'    => Above_Left,
                          when 'L'    => Above_Right,
                          when '7'    => Below_Left,
                          when 'F'    => Below_Right,
                          when '.'    => Damaged,
                          when '-'    => Horizontal,
                          when '#'    => Obstruction,
                          when '|'    => Vertical,
                          when others =>
                            raise Invalid_Input with [1 => Line (Col)]);
                  end loop;
               end;
            end loop;
            IO.Close (Input);
            return Result;
         end;
      end;
   end Read_Input;

   procedure Put_Board (Board : Mainboard) is
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            IO.Put (Representation (Board (Row, Col)));
         end loop;
         IO.New_Line;
      end loop;
   end Put_Board;

   function Price (Board : Mainboard) return Tile_Price is
      Result : Tile_Price := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            Result := @ + Price (Board (Row, Col), Row - 1, Col - 1);
         end loop;
      end loop;
      return Result;
   end Price;

   function Is_On_Board (Board : Mainboard; Row, Col : Natural) return Boolean
   is (Row in Board'Range (1) and then Col in Board'Range (2));

   function Is_On_Board
     (Board : Mainboard; Row, Col : Natural; Dir : Direction) return Boolean
   is (Row + Dir_Offset (Dir).DRow in Board'Range (1)
       and then Col + Dir_Offset (Dir).DCol in Board'Range (2));

   function Position_Obstructed
     (Board : Mainboard; Row, Col : Positive; Dir : Direction) return Boolean
   is (not Is_On_Board (Board, Row, Col, Dir)
       or else
         Board (Row + Dir_Offset (Dir).DRow, Col + Dir_Offset (Dir).DCol)
         = Obstruction);

   function Count_All_Damage (Board : Mainboard) return Natural is
      Result : Natural := 0;
   begin
      for Row in Board'Range (1) loop
         for Col in Board'Range (2) loop
            if Board (Row, Col) = Damaged then
               Result := @ + 1;
            end if;
         end loop;
      end loop;
      return Result;
   end Count_All_Damage;

   function Count_Local_Damage
     (Board : Mainboard; Row, Col : Positive) return Natural
   is
      Result  : Natural := 0;
      To_Do   : Location_Queue;
      Visited : Location_Set;
   begin
      if Board (Row, Col) /= Damaged then
         raise Invalid_Start;
      end if;
      To_Do.Enqueue ((Row, Col));
      Visited.Insert ((Row, Col));
      while Natural (To_Do.Current_Use) > 0 loop
         declare
            Current : Location;
         begin
            To_Do.Dequeue (Current);
            Result := @ + 1;
            for Dir in Direction loop
               declare
                  Next_Row : constant Natural :=
                    Current.Row + Dir_Offset (Dir).DRow;
                  Next_Col : constant Natural :=
                    Current.Col + Dir_Offset (Dir).DCol;
               begin
                  if Is_On_Board (Board, Next_Row, Next_Col)
                    and then Board (Next_Row, Next_Col) = Damaged
                  then
                     declare
                        Next_Loc : constant Location := (Next_Row, Next_Col);
                     begin
                        if not Visited.Contains (Next_Loc) then
                           To_Do.Enqueue (Next_Loc);
                           Visited.Insert (Next_Loc);
                        end if;
                     end;
                  end if;
               end;
            end loop;
         end;
      end loop;
      return Result;
   end Count_Local_Damage;

   function Board_Bounds_Differ (Left, Right : Mainboard) return Boolean
   is (Left'First (1) /= Right'First (1)
       or else Left'First (2) /= Right'First (2)
       or else Left'Last (1) /= Right'Last (1)
       or else Left'Last (2) /= Right'Last (2));

end Mainboards_And_Locations;
