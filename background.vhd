
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity background is
    port (
        pixel_x  : in INTEGER range 0 to 639;
        pixel_y  : in INTEGER range 0 to 479;
        video_on : in STD_LOGIC;

        red      : out STD_LOGIC_VECTOR(3 downto 0);
        green    : out STD_LOGIC_VECTOR(3 downto 0);
        blue     : out STD_LOGIC_VECTOR(3 downto 0)
    );
end background;

architecture Behavioral of background is
begin

    process(pixel_x, pixel_y, video_on)
    begin
        red   <= "0000";
        green <= "0000";
        blue  <= "0000";

        if video_on = '1' then

            -- Okraj herni plochy
            if pixel_x = 0 or pixel_x = 639 or
               pixel_y = 0 or pixel_y = 479 then

                red   <= "0000";
                green <= "1000";
                blue  <= "0000";

            -- Mrizka po 20 pixelech
            elsif (pixel_x mod 20 = 0) or
                  (pixel_y mod 20 = 0) then

                red   <= "0000";
                green <= "0100";
                blue  <= "0000";

            -- Vnitrni plocha
            else
                red   <= "0000";
                green <= "0000";
                blue  <= "0000";
            end if;
        end if;
    end process;

end Behavioral;
