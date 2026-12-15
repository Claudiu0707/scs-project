library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity control_ssd_tb is
end control_ssd_tb;

architecture Behavioral of control_ssd_tb is

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    -- Mouse remains idle during SSD tests
    signal clk100 : std_logic := '0';

    -- Board buttons
    signal BTNL : std_logic := '0';
    signal BTNR : std_logic := '0';
    signal BTNU : std_logic := '0';
    signal BTND : std_logic := '0';
    signal BTNC : std_logic := '0';

    -- Image buffer outputs
    signal enable : std_logic;
    signal write_addr : integer range 0 to 307199;
    signal color : std_logic_vector(11 downto 0);

    -- Memory operation signals
    signal load_request : std_logic;
    signal save_request : std_logic;

    -- Connection between Control Unit and SSD
    signal selected_slot : integer range 0 to 7;
    signal display_enable : std_logic;

    -- Seven segment outputs
    signal AN : std_logic_vector(7 downto 0);
    signal SEG : std_logic_vector(6 downto 0);
    signal DP : std_logic;

begin

    clk <= not clk after 20 ns;
    clk100 <= not clk100 after 5 ns;

    -- Control Unit
    CU: entity work.control_unit
        generic map (
            NUM_SLOTS => 8
        )
        port map (
            clk => clk,
            rst => rst,
            clk100 => clk100,
            data_ready => '0',
            ps2_button_left => '0',
            ps2_button_right => '0',
            ps2_x => (others => '0'),
            ps2_y => (others => '0'),
            cursor_x => open,
            cursor_y => open,
            BTNL => BTNL,
            BTNR => BTNR,
            BTNU => BTNU,
            BTND => BTND,
            BTNC => BTNC,
            enable => enable,
            write_addr => write_addr,
            color => color,
            selected_slot => selected_slot,
            load_request => load_request,
            save_request => save_request,
            display_enable => display_enable
        );

    -- Seven Segment Display Controller
    SSD: entity work.ssd_controller
        port map (
            selected_slot => selected_slot,
            display_enable => display_enable,
            AN => AN,
            SEG => SEG,
            DP => DP
        );

    process

        -- Wait for one clock cycle
        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        -- Simulate one button press
        procedure press_button(
            signal btn : out std_logic
        ) is
        begin
            btn <= '1';
            tick;
            btn <= '0';
            tick;
        end procedure;

        -- Verify displayed digit
        procedure check_digit(
            expected_slot : integer;
            expected_seg : std_logic_vector(6 downto 0)
        ) is
        begin
            assert selected_slot = expected_slot
                report "ERROR: Wrong selected slot"
                severity failure;

            assert display_enable = '1'
                report "ERROR: SSD should be enabled"
                severity failure;

            assert AN = "11111110"
                report "ERROR: Wrong active digit"
                severity failure;

            assert SEG = expected_seg
                report "ERROR: Wrong displayed digit"
                severity failure;

            assert DP = '1'
                report "ERROR: Decimal point active"
                severity failure;
        end procedure;

        -- Verify disabled display
        procedure check_off is
        begin
            assert display_enable = '0'
                report "ERROR: SSD should be disabled"
                severity failure;

            assert AN = "11111111"
                report "ERROR: Anodes should be disabled"
                severity failure;

            assert SEG = "1111111"
                report "ERROR: Segments should be disabled"
                severity failure;

            assert DP = '1'
                report "ERROR: Decimal point active"
                severity failure;
        end procedure;

    begin

        -- TEST 1: Reset
        rst <= '1';
        tick;

        check_off;

        assert selected_slot = 0
            report "ERROR: Wrong reset slot"
            severity failure;

        rst <= '0';
        tick;

        -- TEST 2: SSD disabled in EDIT
        check_off;

        -- TEST 3: EDIT -> SAVE
        press_button(BTNR);

        check_digit(0, "1000000");

        -- TEST 4: Display slot 1
        press_button(BTNU);

        check_digit(1, "1111001");

        -- TEST 5: Display slot 2
        press_button(BTNU);

        check_digit(2, "0100100");

        -- TEST 6: Display slot 3
        press_button(BTNU);

        check_digit(3, "0110000");

        -- TEST 7: Display slot 4
        press_button(BTNU);

        check_digit(4, "0011001");

        -- TEST 8: Display slot 5
        press_button(BTNU);

        check_digit(5, "0010010");

        -- TEST 9: Display slot 6
        press_button(BTNU);

        check_digit(6, "0000010");

        -- TEST 10: Display slot 7
        press_button(BTNU);

        check_digit(7, "1111000");

        -- TEST 11: Wrap around 7 -> 0
        press_button(BTNU);

        check_digit(0, "1000000");

        -- TEST 12: Wrap around 0 -> 7
        press_button(BTND);

        check_digit(7, "1111000");

        -- TEST 13: Previous slot
        press_button(BTND);

        check_digit(6, "0000010");

        -- TEST 14: Keep BTNU pressed
        BTNU <= '1';

        for i in 1 to 5 loop
            tick;
            check_digit(7, "1111000");
        end loop;

        BTNU <= '0';
        tick;

        -- TEST 15: Confirm saving
        BTNC <= '1';
        tick;

        assert save_request = '1'
            report "ERROR: Save request missing"
            severity failure;

        assert load_request = '0'
            report "ERROR: Unexpected load request"
            severity failure;

        check_digit(7, "1111000");

        -- Keep center button pressed
        tick;

        assert save_request = '0'
            report "ERROR: Repeated save request"
            severity failure;

        BTNC <= '0';
        tick;

        -- TEST 16: SAVE -> LOAD
        press_button(BTNR);

        check_digit(7, "1111000");

        -- TEST 17: Change slot in LOAD
        press_button(BTND);

        check_digit(6, "0000010");

        -- TEST 18: LOAD -> EDIT
        BTNR <= '1';
        tick;

        assert load_request = '1'
            report "ERROR: Load request missing"
            severity failure;

        assert save_request = '0'
            report "ERROR: Unexpected save request"
            severity failure;

        check_off;

        BTNR <= '0';
        tick;

        assert load_request = '0'
            report "ERROR: Load request not cleared"
            severity failure;

        -- TEST 19: BTNU in EDIT
        press_button(BTNU);

        check_off;

        assert selected_slot = 6
            report "ERROR: Slot changed in EDIT"
            severity failure;

        -- TEST 20: EDIT -> LOAD
        press_button(BTNL);

        check_digit(6, "0000010");

        -- TEST 21: LOAD -> SAVE
        press_button(BTNL);

        check_digit(6, "0000010");

        -- TEST 22: SAVE -> EDIT
        press_button(BTNL);

        check_off;

        -- TEST 23: Reset while SSD is active
        press_button(BTNR);

        check_digit(6, "0000010");

        rst <= '1';
        tick;

        check_off;

        assert selected_slot = 0
            report "ERROR: Slot reset failed"
            severity failure;

        assert load_request = '0'
               and save_request = '0'
            report "ERROR: Memory request during reset"
            severity failure;

        rst <= '0';
        tick;

        check_off;

        -- TEST 24: Display after reset
        press_button(BTNR);

        check_digit(0, "1000000");

        report "ALL 24 CONTROL UNIT + SSD INTEGRATION TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;