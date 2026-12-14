library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity debouncer_tb is
end debouncer_tb;

architecture Behavioral of debouncer_tb is

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    signal button_in : std_logic := '0';
    signal button_out : std_logic;

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    sim: entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => 4
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => button_in,
            button_out => button_out
        );

    process

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

    begin

        -- TEST 1: Reset
        rst <= '1';

        tick;

        assert button_out = '0'
            report "ERROR: Reset failed"
            severity failure;

        rst <= '0';

        tick;

        assert button_out = '0'
            report "ERROR: Initial button value"
            severity failure;


        -- TEST 2: Short pulse
        button_in <= '1';

        tick;

        button_in <= '0';

        for i in 1 to 8 loop
            tick;

            assert button_out = '0'
                report "ERROR: Short pulse not filtered"
                severity failure;
        end loop;


        -- TEST 3: Bouncing during press
        for i in 1 to 3 loop

            button_in <= '1';

            tick;

            assert button_out = '0'
                report "ERROR: Press bounce detected"
                severity failure;

            button_in <= '0';

            tick;

            assert button_out = '0'
                report "ERROR: Unstable button output"
                severity failure;

        end loop;


        -- TEST 4: Stable button press
        button_in <= '1';

        for i in 1 to 5 loop

            tick;

            assert button_out = '0'
                report "ERROR: Button activated too early"
                severity failure;

        end loop;

        tick;

        assert button_out = '1'
            report "ERROR: Stable press not detected"
            severity failure;


        -- TEST 5: Keep button pressed
        for i in 1 to 10 loop

            tick;

            assert button_out = '1'
                report "ERROR: Held button not stable"
                severity failure;

        end loop;


        -- TEST 6: Bouncing during release
        for i in 1 to 3 loop

            button_in <= '0';

            tick;

            assert button_out = '1'
                report "ERROR: Release bounce detected"
                severity failure;

            button_in <= '1';

            tick;

            assert button_out = '1'
                report "ERROR: Unstable release output"
                severity failure;

        end loop;


        -- TEST 7: Stable button release
        button_in <= '0';

        for i in 1 to 5 loop

            tick;

            assert button_out = '1'
                report "ERROR: Button released too early"
                severity failure;

        end loop;

        tick;

        assert button_out = '0'
            report "ERROR: Stable release not detected"
            severity failure;


        -- TEST 8: Second button press
        button_in <= '1';

        for i in 1 to 6 loop
            tick;
        end loop;

        assert button_out = '1'
            report "ERROR: Second press failed"
            severity failure;


        -- TEST 9: Reset while button is pressed
        rst <= '1';

        tick;

        assert button_out = '0'
            report "ERROR: Reset during press failed"
            severity failure;

        button_in <= '0';
        rst <= '0';

        for i in 1 to 8 loop

            tick;

            assert button_out = '0'
                report "ERROR: Incorrect output after reset"
                severity failure;

        end loop;


        report "ALL 9 DEBOUNCER TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;