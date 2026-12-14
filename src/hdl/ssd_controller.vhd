library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ssd_controller is
    Port (
        -- Inputs from Control Unit
        selected_slot : in integer range 0 to 7;
        display_enable : in std_logic;

        -- Seven Segment Display outputs
        AN : out std_logic_vector(7 downto 0);
        SEG : out std_logic_vector(6 downto 0);
        DP : out std_logic
    );
end ssd_controller;

architecture Behavioral of ssd_controller is

begin

    -- Enable only the rightmost digit
    AN <= "11111110" when display_enable = '1'
          else "11111111";

    -- Disable decimal point
    DP <= '1';

    -- Seven segment decoder
    -- SEG order: g f e d c b a
    process(selected_slot, display_enable)
    begin

        if display_enable = '1' then

            case selected_slot is

                when 0 =>
                    SEG <= "1000000";

                when 1 =>
                    SEG <= "1111001";

                when 2 =>
                    SEG <= "0100100";

                when 3 =>
                    SEG <= "0110000";

                when 4 =>
                    SEG <= "0011001";

                when 5 =>
                    SEG <= "0010010";

                when 6 =>
                    SEG <= "0000010";

                when 7 =>
                    SEG <= "1111000";

                when others =>
                    SEG <= "1111111";

            end case;

        else

            SEG <= "1111111";

        end if;

    end process;

end Behavioral;