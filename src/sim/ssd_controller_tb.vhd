library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ssd_controller_tb is
end ssd_controller_tb;

architecture Behavioral of ssd_controller_tb is

    signal selected_slot : integer range 0 to 7 := 0;
    signal display_enable : std_logic := '0';

    signal AN : std_logic_vector(7 downto 0);
    signal SEG : std_logic_vector(6 downto 0);
    signal DP : std_logic;

begin

    sim: entity work.ssd_controller
        port map (
            selected_slot => selected_slot,
            display_enable => display_enable,
            AN => AN,
            SEG => SEG,
            DP => DP
        );

    process
    begin

        -- TEST 1: Display disabled
        display_enable <= '0';
        wait for 20 ns;

        assert AN = "11111111"
            report "ERROR: Display should be disabled"
            severity failure;

        assert SEG = "1111111"
            report "ERROR: Segments should be disabled"
            severity failure;

        assert DP = '1'
            report "ERROR: Decimal point should be disabled"
            severity failure;

        -- TEST 2: Display enabled, slot 0
        display_enable <= '1';
        selected_slot <= 0;
        wait for 20 ns;

        assert AN = "11111110"
            report "ERROR: Wrong active digit"
            severity failure;

        assert SEG = "1000000"
            report "ERROR: Wrong digit 0"
            severity failure;

        -- TEST 3: Slot 1
        selected_slot <= 1;
        wait for 20 ns;

        assert SEG = "1111001"
            report "ERROR: Wrong digit 1"
            severity failure;

        -- TEST 4: Slot 2
        selected_slot <= 2;
        wait for 20 ns;

        assert SEG = "0100100"
            report "ERROR: Wrong digit 2"
            severity failure;

        -- TEST 5: Slot 3
        selected_slot <= 3;
        wait for 20 ns;

        assert SEG = "0110000"
            report "ERROR: Wrong digit 3"
            severity failure;

        -- TEST 6: Slot 4
        selected_slot <= 4;
        wait for 20 ns;

        assert SEG = "0011001"
            report "ERROR: Wrong digit 4"
            severity failure;

        -- TEST 7: Slot 5
        selected_slot <= 5;
        wait for 20 ns;

        assert SEG = "0010010"
            report "ERROR: Wrong digit 5"
            severity failure;

        -- TEST 8: Slot 6
        selected_slot <= 6;
        wait for 20 ns;

        assert SEG = "0000010"
            report "ERROR: Wrong digit 6"
            severity failure;

        -- TEST 9: Slot 7
        selected_slot <= 7;
        wait for 20 ns;

        assert SEG = "1111000"
            report "ERROR: Wrong digit 7"
            severity failure;

        -- TEST 10: Disable display
        display_enable <= '0';
        wait for 20 ns;

        assert AN = "11111111" and SEG = "1111111"
            report "ERROR: Display not disabled"
            severity failure;

        -- TEST 11: Change slot while disabled
        selected_slot <= 3;
        wait for 20 ns;

        assert AN = "11111111" and SEG = "1111111"
            report "ERROR: Display active while disabled"
            severity failure;

        -- TEST 12: Enable display again
        display_enable <= '1';
        wait for 20 ns;

        assert AN = "11111110" and SEG = "0110000"
            report "ERROR: Display not restored correctly"
            severity failure;

        assert DP = '1'
            report "ERROR: Decimal point active"
            severity failure;

        report "ALL 12 SEVEN SEGMENT TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;