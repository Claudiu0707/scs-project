library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity button_control_tb is
end button_control_tb;

architecture Behavioral of button_control_tb is

    constant CLK_PERIOD : time := 40 ns;
    constant DEBOUNCE_CYCLES : positive := 4;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    -- Physical buttons
    signal BTNL : std_logic := '0';
    signal BTNR : std_logic := '0';
    signal BTNU : std_logic := '0';
    signal BTND : std_logic := '0';
    signal BTNC : std_logic := '0';

    -- Debounced buttons
    signal BTNL_db : std_logic;
    signal BTNR_db : std_logic;
    signal BTNU_db : std_logic;
    signal BTND_db : std_logic;
    signal BTNC_db : std_logic;

    -- Mouse inputs
    signal clk100 : std_logic := '0';
    signal data_ready : std_logic := '0';
    signal ps2_button_left, ps2_button_right : std_logic := '0';
    signal ps2_x, ps2_y : std_logic_vector(8 downto 0) := (others => '0');
    signal X : integer range 0 to 639;
    signal Y : integer range 0 to 479;

    -- Control Unit outputs
    signal enable : std_logic;
    signal write_addr : integer range 0 to 307199;
    signal color : std_logic_vector(11 downto 0);

    signal selected_slot : integer range 0 to 7;
    signal load_request : std_logic;
    signal save_request : std_logic;
    signal display_enable : std_logic;

    -- Save request counter
    signal save_count : integer := 0;

begin

    clk <= not clk after CLK_PERIOD / 2;
    clk100 <= not clk100 after 5 ns;

    -- Button Controller
    BC : entity work.button_controller
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,

            BTNL => BTNL,
            BTNR => BTNR,
            BTNU => BTNU,
            BTND => BTND,
            BTNC => BTNC,

            BTNL_db => BTNL_db,
            BTNR_db => BTNR_db,
            BTNU_db => BTNU_db,
            BTND_db => BTND_db,
            BTNC_db => BTNC_db
        );

    -- Control Unit
    CU : entity work.control_unit
        generic map (
            NUM_SLOTS => 8
        )
        port map (
            clk => clk,
            rst => rst,

            clk100 => clk100,
            data_ready => data_ready,
            ps2_button_left => ps2_button_left,
            ps2_button_right => ps2_button_right,
            ps2_x => ps2_x,
            ps2_y => ps2_y,
            cursor_x => X,
            cursor_y => Y,

            BTNL => BTNL_db,
            BTNR => BTNR_db,
            BTNU => BTNU_db,
            BTND => BTND_db,
            BTNC => BTNC_db,

            enable => enable,
            write_addr => write_addr,
            color => color,

            selected_slot => selected_slot,
            load_request => load_request,
            save_request => save_request,
            display_enable => display_enable
        );

    -- Count save requests
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                save_count <= 0;
            elsif save_request = '1' then
                save_count <= save_count + 1;
            end if;
        end if;
    end process;

    -- Test process
    process

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        procedure wait_cycles(n : positive) is
        begin
            for i in 1 to n loop
                tick;
            end loop;
        end procedure;

        procedure press_button(
            signal btn : out std_logic
        ) is
        begin
            btn <= '1';
            wait_cycles(10);

            btn <= '0';
            wait_cycles(10);
        end procedure;

        procedure bouncing_press(
            signal btn : out std_logic
        ) is
        begin
            btn <= '1';
            tick;

            btn <= '0';
            tick;

            btn <= '1';
            tick;

            btn <= '0';
            tick;

            btn <= '1';
            wait_cycles(10);
        end procedure;

        procedure bouncing_release(
            signal btn : out std_logic
        ) is
        begin
            btn <= '0';
            tick;

            btn <= '1';
            tick;

            btn <= '0';
            tick;

            btn <= '1';
            tick;

            btn <= '0';
            wait_cycles(10);
        end procedure;

        procedure packet(dx, dy : integer; left_btn, right_btn : std_logic) is
        begin
            tick;
            ps2_x <= std_logic_vector(to_signed(dx, 9));
            ps2_y <= std_logic_vector(to_signed(dy, 9));
            ps2_button_left <= left_btn;
            ps2_button_right <= right_btn;
            data_ready <= '1';
            wait until rising_edge(clk100);
            wait for 1 ns;
            data_ready <= '0';
            -- Three edges: synchronize request and capture payload.
            tick;
            tick;
            tick;
        end procedure;

        procedure draw_pixel(
            expected_color : std_logic_vector(11 downto 0)
        ) is
        begin
            packet(100-X, Y-50, '1', '0');
            tick;

            assert enable = '1'
                report "ERROR: Drawing not enabled"
                severity failure;

            assert color = expected_color
                report "ERROR: Incorrect drawing color"
                severity failure;

            assert write_addr = 32100
                report "ERROR: Incorrect pixel address"
                severity failure;

            tick;

            packet(0, 0, '0', '0');
            wait_cycles(3);
        end procedure;

    begin

        -- TEST 1: Reset
        rst <= '1';
        wait_cycles(3);

        assert BTNL_db = '0' and
               BTNR_db = '0' and
               BTNU_db = '0' and
               BTND_db = '0' and
               BTNC_db = '0'
            report "ERROR: Button reset failed"
            severity failure;

        assert enable = '0'
            report "ERROR: Writing during reset"
            severity failure;

        assert selected_slot = 0
            report "ERROR: Slot reset failed"
            severity failure;

        assert display_enable = '0'
            report "ERROR: SSD active after reset"
            severity failure;

        rst <= '0';
        wait_cycles(3);

        -- TEST 2: Default drawing color
        draw_pixel(x"F00");

        -- TEST 3: Reject short button pulse
        BTNR <= '1';
        tick;

        BTNR <= '0';
        wait_cycles(10);

        assert BTNR_db = '0'
            report "ERROR: Short pulse accepted"
            severity failure;

        assert display_enable = '0'
            report "ERROR: Mode changed after short pulse"
            severity failure;

        -- TEST 4: Decrease RED with bouncing
        bouncing_press(BTND);

        assert BTND_db = '1'
            report "ERROR: Stable DOWN not detected"
            severity failure;

        wait_cycles(20);

        bouncing_release(BTND);

        assert BTND_db = '0'
            report "ERROR: DOWN release not detected"
            severity failure;

        -- RED must decrease only once: F -> E
        draw_pixel(x"E00");

        -- TEST 5: Increase RED
        press_button(BTNU);

        draw_pixel(x"F00");

        -- TEST 6: Select GREEN channel
        bouncing_press(BTNC);
        wait_cycles(20);
        bouncing_release(BTNC);

        press_button(BTNU);

        draw_pixel(x"F10");

        -- TEST 7: Select BLUE channel
        press_button(BTNC);
        press_button(BTNU);

        draw_pixel(x"F11");

        -- TEST 8: Return to RED channel
        press_button(BTNC);
        press_button(BTND);

        draw_pixel(x"E11");

        report "RGB BUTTON INTEGRATION TESTS PASSED"
            severity note;

        -- TEST 9: EDIT -> SAVE with bouncing
        bouncing_press(BTNR);

        assert BTNR_db = '1'
            report "ERROR: RIGHT not detected"
            severity failure;

        assert display_enable = '1'
            report "ERROR: SAVE display not enabled"
            severity failure;

        -- Hold RIGHT
        wait_cycles(30);

        bouncing_release(BTNR);

        assert BTNR_db = '0'
            report "ERROR: RIGHT release failed"
            severity failure;

        -- TEST 10: Drawing disabled in SAVE
        packet(0, 0, '1', '0');
        wait_cycles(3);

        assert enable = '0'
            report "ERROR: Drawing allowed in SAVE"
            severity failure;

        packet(0, 0, '0', '0');

        -- TEST 11: Next slot with bouncing
        bouncing_press(BTNU);

        wait_cycles(30);

        assert selected_slot = 1
            report "ERROR: Multiple slot increments"
            severity failure;

        bouncing_release(BTNU);

        assert selected_slot = 1
            report "ERROR: Slot changed during release"
            severity failure;

        -- TEST 12: Previous slot
        press_button(BTND);

        assert selected_slot = 0
            report "ERROR: Slot decrement failed"
            severity failure;

        -- TEST 13: Slot wrap-around
        press_button(BTND);

        assert selected_slot = 7
            report "ERROR: Slot wrap-around failed"
            severity failure;

        press_button(BTNU);

        assert selected_slot = 0
            report "ERROR: Slot wrap-around failed"
            severity failure;

        -- TEST 14: Save confirmation with bouncing
        bouncing_press(BTNC);

        wait_cycles(30);

        assert save_count = 1
            report "ERROR: Incorrect save request count"
            severity failure;

        bouncing_release(BTNC);

        assert save_count = 1
            report "ERROR: Extra save request on release"
            severity failure;

        assert save_request = '0'
            report "ERROR: Save request remains active"
            severity failure;

        -- TEST 15: SAVE -> LOAD
        press_button(BTNR);

        assert display_enable = '1'
            report "ERROR: LOAD display not enabled"
            severity failure;

        -- TEST 16: Slot navigation in LOAD
        press_button(BTNU);

        assert selected_slot = 1
            report "ERROR: LOAD slot selection failed"
            severity failure;

        -- TEST 17: Erasing disabled in LOAD
        packet(0, 0, '0', '1');
        wait_cycles(3);

        assert enable = '0'
            report "ERROR: Erasing allowed in LOAD"
            severity failure;

        packet(0, 0, '0', '0');

        -- TEST 18: LOAD -> EDIT
        press_button(BTNR);

        assert display_enable = '0'
            report "ERROR: EDIT display should be disabled"
            severity failure;

        draw_pixel(x"E11");

        -- TEST 19: EDIT -> LOAD using LEFT
        bouncing_press(BTNL);

        wait_cycles(30);

        bouncing_release(BTNL);

        assert display_enable = '1'
            report "ERROR: LEFT mode change failed"
            severity failure;

        -- TEST 20: LOAD -> EDIT
        press_button(BTNR);

        assert display_enable = '0'
            report "ERROR: Repeated LEFT mode change"
            severity failure;

        report "MODE AND MEMORY SLOT INTEGRATION TESTS PASSED"
            severity note;

        -- TEST 21: Reset while button is pressed
        BTNU <= '1';
        wait_cycles(10);

        assert BTNU_db = '1'
            report "ERROR: UP button not detected"
            severity failure;

        rst <= '1';
        wait_cycles(3);

        assert BTNU_db = '0'
            report "ERROR: Debouncer reset failed"
            severity failure;

        assert selected_slot = 0
            report "ERROR: Slot reset failed"
            severity failure;

        assert display_enable = '0'
            report "ERROR: Mode reset failed"
            severity failure;

        assert enable = '0'
            report "ERROR: Writing during reset"
            severity failure;

        assert load_request = '0' and
               save_request = '0'
            report "ERROR: Memory request reset failed"
            severity failure;

        BTNU <= '0';
        rst <= '0';

        wait_cycles(10);

        -- TEST 22: Default color after reset
        draw_pixel(x"F00");

        report "ALL 22 BUTTON CONTROLLER + CONTROL UNIT TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;