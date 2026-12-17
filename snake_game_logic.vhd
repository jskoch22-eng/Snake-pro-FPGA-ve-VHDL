
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity plocha is
  generic (
    --pro debounce tlacitek
    counter_btn_max : natural := 50000; --50k pulzu clk odpovida 2ms 

    -- natural je cely nezaporny cislo (integer muze byt zaporny)
    screen_x : natural := 640; -- sirka hraci plochy
    screen_y : natural := 480; -- vyska hraci plochy

    -- 32x24 policek, jedno po 20ti pixelech, segment hada a jidlo zabira 1 policko
    box_size : natural := 20;

    --pocatecni ssouradnice hada
    initial_snake_x : natural := 320;
    initial_snake_y : natural := 240;

    max_snake_length : natural := 256;

    -- 25Mhz/3 kde 3 je rychlost had (v hernich 20x20 policcich) a 25Mhz je frekvence hodin
    -- TODO vyresit rychlost a frekvenci  
    ticks_per_step : natural := 25000000/6
  );
  port (
    -- game
    reset_n : in std_logic; -- asynchronni reset, aktivni v log. 0
    clk     : in std_logic;

    btn_up    : in std_logic;
    btn_down  : in std_logic;
    btn_left  : in std_logic;
    btn_right : in std_logic;

    -- vstup z vga, kterej pixel je aktualne vykreslovanej, 10b hodnota
    pixel_x : in std_logic_vector(9 downto 0);
    pixel_y : in std_logic_vector(9 downto 0);

    -- vystup pro vykresleni, binarni bud 1 nebo 0
    is_head   : out std_logic;
    is_body   : out std_logic;
    is_food   : out std_logic;
    game_over : out std_logic
  );
end entity plocha;

architecture scene of plocha is
  -- pole se musi nejdriv takhle zalozit a az pak naplnit, of natural rika ze sem muzou dat jen natural od 0 do screen_x  
  type pole_souradnice is array (0 to max_snake_length - 1) of natural range 0 to screen_x;

  -- tady se naplni pole  
  -- cely to pole se naplni intial hodnotou, kazdej segment bude ze zacatku na stejnym miste  
  signal snake_x : pole_souradnice := (others => initial_snake_x);
  signal snake_y : pole_souradnice := (others => initial_snake_y);

  -- delka hada ze zacatku 3 segmenty (hlava pozice 0, telo 1 a 2)
  -- !!vsechny ostatni segmenty taky existujou v poli ale jsou vsechny na stejnym miste  
  signal snake_length : natural range 1 to max_snake_length := 3;

  -- nejaka pocatecni pozice jidla 
  signal food_x : natural range 0 to screen_x - box_size := 160;
  signal food_y : natural range 0 to screen_y - box_size := 120;

  -- smer pohybu, type dir je jako enum v ccku
  type dir is (DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT);
  signal current_dir : dir := DIR_RIGHT; -- na zacatku jede doprava
  signal next_dir    : dir := DIR_RIGHT; -- smer pro pristi krok

  -- signal pro game over
  signal game_over_reg : std_logic := '0';

  -- prepocet z bin na dek
  signal pix_x_num : natural range 0 to 1023;
  signal pix_y_num : natural range 0 to 1023;

  -- signal pro debounce tlacitek  
  signal counter_btn : natural range 0 to (counter_btn_max -1) := 0;

  -- timing
  signal tick_counter : natural range 0 to ticks_per_step - 1 := 0;
  signal move_tick    : std_logic                             := '0'; -- bude '1' na jediny takt hodin, kdy se ma had pohnout

  -- generator nahodnejch cisel v tyhle picovine se dela pres posuvnej reg  
  signal lfsr : std_logic_vector(15 downto 0) := x"ACE1";

begin
  -- prevod 10b na dek 
  pix_x_num <= to_integer(unsigned(pixel_x));
  pix_y_num <= to_integer(unsigned(pixel_y));

  -- game_over by neslo cist pac je to out, musi se to nejdriv ulozit do registru a pak zaregistrovat na vystup
  game_over <= game_over_reg;

  -- proces vykresleni, reaguje na zmenu souradnic
  process (pix_x_num, pix_y_num, snake_x, snake_y, snake_length, food_x, food_y)
  begin
    -- vynulovani hodnot, do for to dat nemuzu, protoze tenhle jazyk je mrdka 
    is_body <= '0';

    -- zjisteni jestli je na pixelu jidlo
    -- jidlo 20x20 pix, kontroluju zleva a shora jestli je je ve 20ti pix 
    if (pix_x_num >= food_x and pix_x_num < food_x + box_size) and
      (pix_y_num >= food_y and pix_y_num < food_y + box_size) then
      is_food <= '1';
    else
      is_food <= '0';
    end if;

    -- to samy, ale kontroluju kde je hlava  (pozice 0 v poli snake_x a snake_y)
    if (pix_x_num >= snake_x(0) and pix_x_num < snake_x(0) + box_size) and
      (pix_y_num >= snake_y(0) and pix_y_num < snake_y(0) + box_size) then
      is_head <= '1';
    else
      is_head <= '0';
    end if;

    -- kontrola pozice clanku tela  
    for i in 1 to max_snake_length - 1 loop
      if i < snake_length then
        if (pix_x_num >= snake_x(i) and pix_x_num < snake_x(i) + box_size) and
          (pix_y_num >= snake_y(i) and pix_y_num < snake_y(i) + box_size) then
          is_body <= '1';
        end if;
      end if;
    end loop;

  end process;

  -- proces pro casovani rychlosti hada
  -- kontroluju kolik taktu clk probehlo a hejbu jen v nekterejch, pocita se to nahore v generic  
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      tick_counter <= 0;
      move_tick    <= '0';
    elsif rising_edge(clk) then
      if game_over_reg = '0' then
        if tick_counter = ticks_per_step - 1 then
          tick_counter <= 0;
          move_tick    <= '1'; -- udela krok  behem 1 taktu clk
        else
          tick_counter <= tick_counter + 1;
          move_tick    <= '0'; -- po zbytek clk stoji, ceka az zas bude na deleny f
        end if;
      else
        move_tick <= '0'; -- kdyz je game over casovac stoji
      end if;
    end if;
  end process;

  -- proces pro cteni tlacitek
  --musi se zakazat otocka o 180  
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      counter_btn <= 0;
      next_dir    <= DIR_RIGHT; --defualtne po startu jede doprava
    elsif rising_edge(clk) then
      if counter_btn = (counter_btn_max - 1) then --nascitavam clk, po urcity dobe ctu btn  
        counter_btn <= 0;
        if btn_up = '1' and next_dir /= DIR_DOWN then
          next_dir <= DIR_UP; --nastavi se priznak jakym smere pojede, /= je tam aby se nedalo otocit o 180
        elsif btn_down = '1' and next_dir /= DIR_UP then
          next_dir <= DIR_DOWN;
        elsif btn_left = '1' and next_dir /= DIR_RIGHT then
          next_dir <= DIR_LEFT;
        elsif btn_right = '1' and next_dir /= DIR_LEFT then
          next_dir <= DIR_RIGHT;
        end if;
      else
        counter_btn <= counter_btn + 1;
      end if;
    end if;
  end process;
  -- generace pseudonahodnyho cisla, nesnasim to je to zkurveny  
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      lfsr <= x"ACE1";
    elsif rising_edge(clk) then
      -- posun o bit doleva, neni to uplne nahodny, bude to podle seedu ale tahle v tyhle kundovine to jinak neudelam  
      lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));
    end if;
  end process;

  -- hlavni herni smycka 
  process (clk, reset_n)
    -- lokalni promenny se v tyhle kundovine nenulujou, takze co se do tyhle kokotiny nastavi tam zustane  
    -- variable jako signal, ale musi to bejt tady jinak by se to aktualizovalo az po tom co proces skonci 
    -- absoltni picovina 
    variable new_head_x : integer;
    variable new_head_y : integer;
    variable collision  : std_logic;

  begin
    -- default po resetu 
    if reset_n = '0' then
      snake_x       <= (others => initial_snake_x);
      snake_y       <= (others => initial_snake_y);
      snake_length  <= 3;
      food_x        <= 160;
      food_y        <= 120;
      current_dir   <= DIR_RIGHT;
      game_over_reg <= '0';

    elsif rising_edge(clk) then
      -- pohyb ne pri kazdym taktu ale jen pri move_tick priznaku 
      if game_over_reg = '0' and move_tick = '1' then
        current_dir <= next_dir;

        -- nova pozice hlavy  
        new_head_x := snake_x(0);
        new_head_y := snake_y(0);

        collision := '0';

        -- takhle se tady pise case prej, mrdka
        -- hlve se zmeni x nebo y podle toho kam chce, pojede vzdycky o box_size 
        case next_dir is
          when DIR_UP    => new_head_y    := new_head_y - box_size;
          when DIR_DOWN  => new_head_y  := new_head_y + box_size;
          when DIR_LEFT  => new_head_x  := new_head_x - box_size;
          when DIR_RIGHT => new_head_x := new_head_x + box_size;
        end case;

        -- kolize s okrajem
        if new_head_x < 0 or new_head_x >= screen_x or
          new_head_y < 0 or new_head_y >= screen_y then
          collision := '1';
        end if;

        -- kolize s telem  
        for i in 1 to max_snake_length - 1 loop
          if i < snake_length - 1 then --tady aby se ignorovali ty nevyuzity segmenty hada, ktery jsou na pozici hlavy 
            if new_head_x = snake_x(i) and new_head_y = snake_y(i) then
              collision := '1';
            end if;
          end if;
        end loop;

        --pohyb  
        if collision = '1' then
          game_over_reg <= '1';
        else
          -- posun clanku k hlave 
          for i in max_snake_length - 1 downto 1 loop
            if i < snake_length then
              snake_x(i) <= snake_x(i - 1);
              snake_y(i) <= snake_y(i - 1);
            end if;
          end loop;

          -- nova pozice hlavy  
          snake_x(0) <= new_head_x;
          snake_y(0) <= new_head_y;

          -- kontrola jestli neco sezral 
          if new_head_x = food_x and new_head_y = food_y then
            if snake_length < max_snake_length then
              snake_length <= snake_length + 1;
            end if;

            -- TOHLE JE FAKT MRDKA
            -- spawn jidla, mel by bejt pseudonadnej ale kdo vi u tyhle pracurakoviny
            -- osa x 5 bitu da cislo da max 31, vynasobim box_size
            food_x <= to_integer(unsigned(lfsr(4 downto 0))) * box_size;

            -- 24 radku, odectu 8  
            if to_integer(unsigned(lfsr(9 downto 5))) < (screen_y / box_size) then
              food_y <= to_integer(unsigned(lfsr(9 downto 5))) * box_size;
            else
              food_y <= (to_integer(unsigned(lfsr(9 downto 5))) - 8) * box_size;

            end if;
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture scene;
