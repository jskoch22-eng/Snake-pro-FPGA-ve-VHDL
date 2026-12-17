
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity rgb_mixer is
    port (
        bg_red   : in STD_LOGIC_VECTOR(9 downto 0);
        bg_green : in STD_LOGIC_VECTOR(9 downto 0);
        bg_blue  : in STD_LOGIC_VECTOR(9 downto 0);

        snake_on    : in STD_LOGIC;
        snake_red   : in STD_LOGIC_VECTOR(9 downto 0);
        snake_green : in STD_LOGIC_VECTOR(9 downto 0);
        snake_blue  : in STD_LOGIC_VECTOR(9 downto 0);

        food_on    : in STD_LOGIC;
        food_red   : in STD_LOGIC_VECTOR(9 downto 0);
        food_green : in STD_LOGIC_VECTOR(9 downto 0);
        food_blue  : in STD_LOGIC_VECTOR(9 downto 0);

        red   : out STD_LOGIC_VECTOR(9 downto 0);
        green : out STD_LOGIC_VECTOR(9 downto 0);
        blue  : out STD_LOGIC_VECTOR(9 downto 0)
    );
end rgb_mixer;

architecture Behavioral of rgb_mixer is
begin

    process(
    bg_red, bg_green, bg_blue,
    snake_on, snake_red, snake_green, snake_blue,
    food_on, food_red, food_green, food_blue
)
    begin

        --Dodání priority vykreslení 
        --Logika je style:Je tam Had? Ne. Je tam Jídlo? Ne. Hmm tak to nakresli pozadí

        if snake_on = '1' then      --Je tam Had?

            red   <= snake_red;     --ANO Maluj Hada
            green <= snake_green;
            blue  <= snake_blue;
                                    --NE
        elsif food_on = '1' then    --Je tam Jídlo?

            red   <= food_red;      --ANO Maluj Jídlo
            green <= food_green;
            blue  <= food_blue;
                                    --NE
        else                        --Hmm tak to nakreli Pozadí

            red   <= bg_red;
            green <= bg_green;
            blue  <= bg_blue;

        end if;

    end process;

end Behavioral;
