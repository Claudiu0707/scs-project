library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity debouncer is

    generic (
        DEBOUNCE_CYCLES : positive := 1000000
    );

    Port (
        clk : in std_logic;
        rst : in std_logic;
        button_in : in std_logic;
        button_out : out std_logic
    );

end debouncer;

architecture Behavioral of debouncer is

    -- Synchronization registers
    signal Q1 : std_logic := '0';
    signal Q2 : std_logic := '0';

    -- Stable button value
    signal stable_button : std_logic := '0';

    -- Debounce counter
    signal counter : integer range 0 to DEBOUNCE_CYCLES-1 := 0;

begin

    -- Button synchronization
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                Q1 <= '0';
                Q2 <= '0';
            else
                Q1 <= button_in;
                Q2 <= Q1;
            end if;
        end if;
    end process;

    -- Debounce logic
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                counter <= 0;
                stable_button <= '0';

            elsif Q2 = stable_button then

                counter <= 0;

            else

                if counter = DEBOUNCE_CYCLES-1 then

                    stable_button <= Q2;
                    counter <= 0;

                else

                    counter <= counter + 1;

                end if;

            end if;

        end if;
    end process;

    button_out <= stable_button;

end Behavioral;