library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


--Oprava dvojitĂ© dekladace
entity snake_de2_top is
    port (
        -- Zakladni hodinovy signal a reset
        CLK   : in STD_LOGIC;
        RESET : in STD_LOGIC; -- predpokladame aktivni v '1' jako u kolegy

        -- Tlacitka pro ovladani hada (pridano z tveho modulu)
        BTN_UP    : in STD_LOGIC;
        BTN_DOWN  : in STD_LOGIC;
        BTN_LEFT  : in STD_LOGIC;
        BTN_RIGHT : in STD_LOGIC;

        -- VGA vystupy (zustavaji stejne jako u kolegy)
        VGA_CLK     : out STD_LOGIC;
        VGA_HS      : out STD_LOGIC;
        VGA_VS      : out STD_LOGIC;
        VGA_BLANK_N : out STD_LOGIC;
        VGA_SYNC_N  : out STD_LOGIC;
        VGA_R       : out STD_LOGIC_VECTOR(9 downto 0);
        VGA_G       : out STD_LOGIC_VECTOR(9 downto 0);
        VGA_B       : out STD_LOGIC_VECTOR(9 downto 0)
    );
end snake_de2_top
;

architecture Structural of snake_de2_top is

    -- Pomocne signaly pro prevod rozhrani mezi tebou a kolegou
    signal reset_n       : STD_LOGIC;
    signal pixel_x_vec   : STD_LOGIC_VECTOR(9 downto 0);
    signal pixel_y_vec   : STD_LOGIC_VECTOR(9 downto 0);

    -- Vystupy z tveho modulu plocha
    signal is_head       : STD_LOGIC;
    signal is_body       : STD_LOGIC;
    signal is_food       : STD_LOGIC;
    signal game_over     : STD_LOGIC;

    -- VGA synchronizace (od kolegy)
    signal pixel_clk : STD_LOGIC;
    signal pixel_x   : INTEGER range 0 to 639;
    signal pixel_y   : INTEGER range 0 to 479;
    signal video_on  : STD_LOGIC;

    -- Background RGB (4 bity -> 10 bitu)
    signal bg_red_4   : STD_LOGIC_VECTOR(3 downto 0);
    signal bg_green_4 : STD_LOGIC_VECTOR(3 downto 0);
    signal bg_blue_4  : STD_LOGIC_VECTOR(3 downto 0);
    signal bg_red     : STD_LOGIC_VECTOR(9 downto 0);
    signal bg_green   : STD_LOGIC_VECTOR(9 downto 0);
    signal bg_blue    : STD_LOGIC_VECTOR(9 downto 0);

    -- Snake RGB (pripravene pro koleguv mixer)
    signal snake_on    : STD_LOGIC;
    signal snake_red   : STD_LOGIC_VECTOR(9 downto 0);
    signal snake_green : STD_LOGIC_VECTOR(9 downto 0);
    signal snake_blue  : STD_LOGIC_VECTOR(9 downto 0);

    -- Food RGB (pripravene pro koleguv mixer)
    signal food_red   : STD_LOGIC_VECTOR(9 downto 0);
    signal food_green : STD_LOGIC_VECTOR(9 downto 0);
    signal food_blue  : STD_LOGIC_VECTOR(9 downto 0);

begin

    -- Prevod polarity resetu a typu souradnic pro tvuj modul
    reset_n     <= not RESET;
    pixel_x_vec <= std_logic_vector(to_unsigned(pixel_x, 10));
    pixel_y_vec <= std_logic_vector(to_unsigned(pixel_y, 10));

    ------------------------------------------------
    -- 1. VGA SYNCHRONIZATION (koleguv modul)
    ------------------------------------------------
    VGA_SYNC: entity work.vga_sync
        port map (
            CLK           => CLK,
            RESET         => RESET,
            VGA_HS        => VGA_HS,
            VGA_VS        => VGA_VS,
            pixel_clk_out => pixel_clk,
            pixel_x       => pixel_x,
            pixel_y       => pixel_y,
            video_on      => video_on
        );

    VGA_CLK     <= pixel_clk;
    VGA_BLANK_N <= video_on;
    VGA_SYNC_N  <= '0';

    ------------------------------------------------
    -- 2. HERNI LOGIKA A DETEKCE OBJEKTU (tvuj modul plocha)
    ------------------------------------------------
    GAME_LOGIC: entity work.plocha
        port map (
            reset_n   => reset_n,
            clk       => pixel_clk, -- DULEZITE: pouzivame 25 MHz pixel_clk!
            btn_up    => not BTN_UP,
            btn_down  => not BTN_DOWN,
            btn_left  => not BTN_LEFT,
            btn_right => not BTN_RIGHT,
            pixel_x   => pixel_x_vec,
            pixel_y   => pixel_y_vec,
            is_head   => is_head,
            is_body   => is_body,
            is_food   => is_food,
            game_over => game_over
        );

    ------------------------------------------------
    -- 3. BACKGROUND (koleguv modul - mrizka a okraj)
    ------------------------------------------------
    BACKGROUND: entity work.background
        port map (
            pixel_x  => pixel_x,
            pixel_y  => pixel_y,
            video_on => video_on,
            red      => bg_red_4,
            green    => bg_green_4,
            blue     => bg_blue_4
        );

    bg_red   <= bg_red_4 & bg_red_4 & bg_red_4(3 downto 2);
    bg_green <= bg_green_4 & bg_green_4 & bg_green_4(3 downto 2);
    bg_blue  <= bg_blue_4 & bg_blue_4 & bg_blue_4(3 downto 2);

    ------------------------------------------------
    -- 4. BARVY PRO HADA A JIDLO (nahrada snake/food_renderer)
    ------------------------------------------------
    snake_on <= is_head or is_body;

    -- Barva hada (stejne barvy, jake vybral kolega: jasne zelena hlava, tmavsi telo)
    -- Bonus: kdyz nastane game_over, had zcervena/zfialovi
    process(is_head, game_over)
    begin
        if game_over = '1' then
            snake_red   <= "1111111111";
            snake_green <= "0000000000";
            snake_blue  <= "1111111111";
        elsif is_head = '1' then
            snake_red   <= "0000000000";
            snake_green <= "1111111111";
            snake_blue  <= "0000000000";
        else
            snake_red   <= "0000000000";
            snake_green <= "0110000000";
            snake_blue  <= "0000000000";
        end if;
    end process;

    -- Barva jidla (cervena jako u kolegy)
    food_red   <= "1111111111";
    food_green <= "0000000000";
    food_blue  <= "0000000000";

    ------------------------------------------------
    -- 5. RGB MIXER (koleguv modul)
    ------------------------------------------------
    MIXER: entity work.rgb_mixer
        port map (
            bg_red      => bg_red,
            bg_green    => bg_green,
            bg_blue     => bg_blue,
            snake_on    => snake_on,
            snake_red   => snake_red,
            snake_green => snake_green,
            snake_blue  => snake_blue,
            food_on     => is_food,
            food_red    => food_red,
            food_green  => food_green,
            food_blue   => food_blue,
            red         => VGA_R,
            green       => VGA_G,
            blue        => VGA_B
        );

end Structural;