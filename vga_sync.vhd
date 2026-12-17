
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vga_sync is
    port (
        CLK       : in  STD_LOGIC;
        RESET     : in  STD_LOGIC;

        VGA_HS    : out STD_LOGIC;
        VGA_VS    : out STD_LOGIC;

        pixel_clk_out : out STD_LOGIC;

        pixel_x   : out INTEGER range 0 to 639;
        pixel_y   : out INTEGER range 0 to 479;

        video_on  : out STD_LOGIC
    );
end vga_sync;

architecture Behavioral of vga_sync is

    signal pixel_clk : STD_LOGIC := '0';
    


    signal h_count : INTEGER range 0 to 799 := 0;
    signal v_count : INTEGER range 0 to 524 := 0;

begin

    -- Přizazení pixel clocku
    pixel_clk_out <= pixel_clk;

    -- Deleni frekvence 50 MHz na 25 MHz
    process(CLK)
    begin
        if rising_edge(CLK) then
            pixel_clk <= not pixel_clk;
        end if;
    end process;

    -- VGA casovani
    process(pixel_clk, RESET)
    begin
        if RESET = '1' then
            h_count <= 0;
            v_count <= 0;

        elsif rising_edge(pixel_clk) then

            if h_count = 799 then
                h_count <= 0;

                if v_count = 524 then
                    v_count <= 0;
                else
                    v_count <= v_count + 1;
                end if;

            else
                h_count <= h_count + 1;
            end if;

        end if;
    end process;

    -- Horizontalni synchronizace
    VGA_HS <= '0' when h_count < 96 else '1';

    -- Vertikalni synchronizace
    VGA_VS <= '0' when v_count < 2 else '1';

    -- Viditelna oblast obrazovky
    video_on <= '1'
        when h_count >= 144 and h_count < 784
        and v_count >= 35 and v_count < 515
        else '0';

    -- Souradnice pixelu
    pixel_x <= h_count - 144
        when h_count >= 144 and h_count < 784
        else 0;

    pixel_y <= v_count - 35
        when v_count >= 35 and v_count < 515
        else 0;

end Behavioral;
