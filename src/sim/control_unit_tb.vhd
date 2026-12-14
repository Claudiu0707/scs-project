library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity control_unit_tb is
end control_unit_tb;

architecture Behavioral of control_unit_tb is

    constant NUM_SLOTS : positive := 8;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    -- Mouse inputs
    signal L : std_logic := '0';
    signal R : std_logic := '0';
    signal X : integer range 0 to 639 := 0;
    signal Y : integer range 0 to 479 := 0;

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

    -- Memory outputs
    signal selected_slot : integer range 0 to NUM_SLOTS-1;
    signal load_request : std_logic;
    signal save_request : std_logic;

    -- SSD output
    signal display_enable : std_logic;

begin

    clk <= not clk after 20 ns;

    sim: entity work.control_unit
        generic map (
            NUM_SLOTS => NUM_SLOTS
        )
        port map (
            clk => clk,
            rst => rst,

            L => L,
            R => R,
            X => X,
            Y => Y,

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

    process

        -- Wait for one clock cycle
        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        -- Press and release a board button
        procedure press_button(
            signal btn : out std_logic
        ) is
        begin
            btn <= '1';
            tick;

            btn <= '0';
            tick;
        end procedure;

        -- Reset the control unit
        procedure reset_unit is
        begin
            L <= '0';
            R <= '0';

            BTNL <= '0';
            BTNR <= '0';
            BTNU <= '0';
            BTND <= '0';
            BTNC <= '0';

            rst <= '1';
            tick;

            rst <= '0';
            tick;
        end procedure;

        -- Test drawing a pixel
        procedure draw_pixel(
            constant px : in integer;
            constant py : in integer;
            constant expected_color :
                in std_logic_vector(11 downto 0)
        ) is
        begin
            X <= px;
            Y <= py;
            L <= '1';

            tick;

            assert enable = '1'
                report "ERROR: Drawing not enabled"
                severity failure;

            assert write_addr = py * 640 + px
                report "ERROR: Wrong pixel address"
                severity failure;

            assert color = expected_color
                report "ERROR: Wrong drawing color"
                severity failure;

            tick;

            assert enable = '0'
                report "ERROR: Write pulse too long"
                severity failure;

            L <= '0';
            tick;
        end procedure;

    begin

        ------------------------------------------------
        -- SECTION 1: RESET TESTS
        ------------------------------------------------

        rst <= '1';
        tick;

        assert enable = '0'
            report "ERROR: Write active during reset"
            severity failure;

        assert selected_slot = 0
            report "ERROR: Slot reset failed"
            severity failure;

        assert load_request = '0'
            report "ERROR: Load active during reset"
            severity failure;

        assert save_request = '0'
            report "ERROR: Save active during reset"
            severity failure;

        assert display_enable = '0'
            report "ERROR: SSD active during reset"
            severity failure;

        assert write_addr = 0
            report "ERROR: Address reset failed"
            severity failure;

        assert color = x"000"
            report "ERROR: Saved color reset failed"
            severity failure;

        rst <= '0';
        tick;

        assert enable = '0'
            report "ERROR: IDLE should not write"
            severity failure;

        assert display_enable = '0'
            report "ERROR: SSD active in EDIT mode"
            severity failure;

        report "RESET TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 2: PIXEL DRAWING TESTS
        ------------------------------------------------

        -- Draw red pixel at (100, 50)
        X <= 100;
        Y <= 50;
        L <= '1';

        tick;

        assert enable = '1'
            report "ERROR: Drawing not enabled"
            severity failure;

        assert write_addr = 32100
            report "ERROR: Wrong drawing address"
            severity failure;

        assert color = x"F00"
            report "ERROR: Initial color is not red"
            severity failure;

        -- Write must last one clock cycle
        tick;

        assert enable = '0'
            report "ERROR: Write should be disabled"
            severity failure;

        -- Same position
        for i in 1 to 3 loop
            tick;

            assert enable = '0'
                report "ERROR: Repeated pixel write"
                severity failure;
        end loop;

        -- Mouse movement on X
        X <= 101;
        tick;

        assert enable = '1'
            report "ERROR: X movement not detected"
            severity failure;

        assert write_addr = 32101
            report "ERROR: Wrong address after X movement"
            severity failure;

        tick;

        -- Mouse movement on Y
        Y <= 51;
        tick;

        assert enable = '1'
            report "ERROR: Y movement not detected"
            severity failure;

        assert write_addr = 32741
            report "ERROR: Wrong address after Y movement"
            severity failure;

        tick;

        -- Release mouse button
        L <= '0';
        tick;

        assert enable = '0'
            report "ERROR: Write active after release"
            severity failure;

        -- Press again at same position
        draw_pixel(101, 51, x"F00");

        ------------------------------------------------
        -- SECTION 3: ERASING TESTS
        ------------------------------------------------

        R <= '1';
        tick;

        assert enable = '1'
            report "ERROR: Erasing not enabled"
            severity failure;

        assert color = x"FFF"
            report "ERROR: Erase color should be white"
            severity failure;

        tick;

        -- Move while erasing
        X <= 102;
        tick;

        assert enable = '1'
            report "ERROR: Erase movement not detected"
            severity failure;

        assert write_addr = 32742
            report "ERROR: Wrong erase address"
            severity failure;

        assert color = x"FFF"
            report "ERROR: Wrong erase color"
            severity failure;

        tick;

        R <= '0';
        tick;

        assert enable = '0'
            report "ERROR: Erasing active after release"
            severity failure;

        -- Both mouse buttons pressed
        L <= '1';
        R <= '1';
        tick;

        assert enable = '1'
            report "ERROR: Both mouse buttons ignored"
            severity failure;

        assert color = x"F00"
            report "ERROR: Left mouse priority failed"
            severity failure;

        tick;

        L <= '0';
        R <= '0';
        tick;

        report "PIXEL DRAWING AND ERASING TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 4: RGB COLOR TESTS
        ------------------------------------------------

        reset_unit;

        -- Initial color
        draw_pixel(100, 50, x"F00");

        -- RED: 15 -> 14
        press_button(BTND);

        draw_pixel(101, 50, x"E00");

        -- RED: 14 -> 15
        press_button(BTNU);

        draw_pixel(102, 50, x"F00");

        -- RED upper limit
        press_button(BTNU);

        draw_pixel(103, 50, x"F00");

        -- RED -> GREEN
        press_button(BTNC);

        -- GREEN: 0 -> 1
        press_button(BTNU);

        draw_pixel(104, 50, x"F10");

        -- GREEN: 1 -> 2
        press_button(BTNU);

        draw_pixel(105, 50, x"F20");

        -- GREEN: 2 -> 1
        press_button(BTND);

        draw_pixel(106, 50, x"F10");

        -- GREEN -> BLUE
        press_button(BTNC);

        -- BLUE: 0 -> 1
        press_button(BTNU);

        draw_pixel(107, 50, x"F11");

        -- BLUE: 1 -> 0
        press_button(BTND);

        draw_pixel(108, 50, x"F10");

        -- BLUE lower limit
        press_button(BTND);

        draw_pixel(109, 50, x"F10");

        -- BLUE: 0 -> 1
        press_button(BTNU);

        draw_pixel(110, 50, x"F11");

        -- BLUE -> RED
        press_button(BTNC);

        press_button(BTND);

        draw_pixel(111, 50, x"E11");

        -- RED lower limit
        for i in 1 to 14 loop
            press_button(BTND);
        end loop;

        draw_pixel(112, 50, x"011");

        press_button(BTND);

        draw_pixel(113, 50, x"011");

        -- RED upper limit
        for i in 1 to 15 loop
            press_button(BTNU);
        end loop;

        draw_pixel(114, 50, x"F11");

        press_button(BTNU);

        draw_pixel(115, 50, x"F11");

        -- Hold BTND: only one decrement
        BTND <= '1';

        for i in 1 to 5 loop
            tick;
        end loop;

        BTND <= '0';
        tick;

        draw_pixel(116, 50, x"E11");

        -- Test color change while drawing
        X <= 117;
        Y <= 50;
        L <= '1';

        tick;

        assert enable = '1' and color = x"E11"
            report "ERROR: Initial drawing color"
            severity failure;

        tick;

        BTND <= '1';
        tick;

        BTND <= '0';
        tick;

        assert enable = '1' and color = x"D11"
            report "ERROR: Color change while drawing"
            severity failure;

        tick;

        L <= '0';
        tick;

        report "RGB COLOR TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 5: OPERATION MODE TESTS
        ------------------------------------------------

        reset_unit;

        -- EDIT -> SAVE
        press_button(BTNR);

        L <= '1';
        X <= 200;
        Y <= 100;

        tick;

        assert enable = '0'
            report "ERROR: Drawing allowed in SAVE"
            severity failure;

        -- SAVE -> LOAD
        press_button(BTNR);

        assert enable = '0'
            report "ERROR: Drawing allowed in LOAD"
            severity failure;

        -- LOAD -> EDIT
        press_button(BTNR);

        assert enable = '1'
            report "ERROR: Drawing not restored in EDIT"
            severity failure;

        assert write_addr = 64200
            report "ERROR: Wrong address after mode change"
            severity failure;

        tick;

        L <= '0';
        tick;

        -- EDIT -> LOAD
        press_button(BTNL);

        R <= '1';
        tick;

        assert enable = '0'
            report "ERROR: Erasing allowed in LOAD"
            severity failure;

        -- LOAD -> SAVE
        press_button(BTNL);

        assert enable = '0'
            report "ERROR: Erasing allowed in SAVE"
            severity failure;

        -- SAVE -> EDIT
        press_button(BTNL);

        assert enable = '1' and color = x"FFF"
            report "ERROR: Erasing not restored in EDIT"
            severity failure;

        tick;

        R <= '0';
        tick;

        -- Hold right button
        BTNR <= '1';

        for i in 1 to 5 loop
            tick;
        end loop;

        BTNR <= '0';
        tick;

        L <= '1';
        tick;

        assert enable = '0'
            report "ERROR: Repeated mode changes"
            severity failure;

        -- One left press returns to EDIT
        press_button(BTNL);

        assert enable = '1'
            report "ERROR: Held button changed mode repeatedly"
            severity failure;

        tick;

        L <= '0';
        tick;

        report "OPERATION MODE TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 6: MEMORY SLOT TESTS
        ------------------------------------------------

        reset_unit;

        assert selected_slot = 0
            report "ERROR: Initial slot is not zero"
            severity failure;

        -- Slot must not change in EDIT
        press_button(BTNU);

        assert selected_slot = 0
            report "ERROR: Slot changed in EDIT"
            severity failure;

        press_button(BTND);

        assert selected_slot = 0
            report "ERROR: Slot changed in EDIT"
            severity failure;

        -- EDIT -> SAVE
        press_button(BTNR);

        -- Test all slots
        for i in 1 to NUM_SLOTS-1 loop

            press_button(BTNU);

            assert selected_slot = i
                report "ERROR: Wrong next slot"
                severity failure;

        end loop;

        -- Wrap from 7 to 0
        press_button(BTNU);

        assert selected_slot = 0
            report "ERROR: Slot upper wrap failed"
            severity failure;

        -- Wrap from 0 to 7
        press_button(BTND);

        assert selected_slot = NUM_SLOTS-1
            report "ERROR: Slot lower wrap failed"
            severity failure;

        -- Test decreasing slots
        for i in NUM_SLOTS-2 downto 0 loop

            press_button(BTND);

            assert selected_slot = i
                report "ERROR: Wrong previous slot"
                severity failure;

        end loop;

        -- Hold BTNU
        BTNU <= '1';

        for i in 1 to 5 loop
            tick;
        end loop;

        BTNU <= '0';
        tick;

        assert selected_slot = 1
            report "ERROR: Repeated slot increment"
            severity failure;

        -- SAVE -> LOAD
        press_button(BTNR);

        assert selected_slot = 1
            report "ERROR: Slot lost after mode change"
            severity failure;

        press_button(BTNU);

        assert selected_slot = 2
            report "ERROR: Slot increment failed in LOAD"
            severity failure;

        press_button(BTND);

        assert selected_slot = 1
            report "ERROR: Slot decrement failed in LOAD"
            severity failure;

        -- LOAD -> EDIT
        press_button(BTNR);

        assert selected_slot = 1
            report "ERROR: Slot lost in EDIT"
            severity failure;

        reset_unit;

        assert selected_slot = 0
            report "ERROR: Slot reset failed"
            severity failure;

        report "MEMORY SLOT TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 7: SAVE REQUEST TESTS
        ------------------------------------------------

        reset_unit;

        -- BTNC in EDIT must not save
        press_button(BTNC);

        assert save_request = '0'
            report "ERROR: Save request in EDIT"
            severity failure;

        -- EDIT -> SAVE
        press_button(BTNR);

        press_button(BTNU);
        press_button(BTNU);
        press_button(BTNU);

        assert selected_slot = 3
            report "ERROR: Wrong save slot"
            severity failure;

        -- Confirm saving
        BTNC <= '1';
        tick;

        assert save_request = '1'
            report "ERROR: Save request not generated"
            severity failure;

        assert load_request = '0'
            report "ERROR: Load active during save"
            severity failure;

        assert selected_slot = 3
            report "ERROR: Wrong slot during save"
            severity failure;

        -- Request must last one cycle
        tick;

        assert save_request = '0'
            report "ERROR: Save request too long"
            severity failure;

        -- Keep center button pressed
        for i in 1 to 4 loop

            tick;

            assert save_request = '0'
                report "ERROR: Repeated save request"
                severity failure;

        end loop;

        BTNC <= '0';
        tick;

        -- Second save request
        BTNC <= '1';
        tick;

        assert save_request = '1'
            report "ERROR: Second save request failed"
            severity failure;

        BTNC <= '0';
        tick;

        assert save_request = '0'
            report "ERROR: Save request not cleared"
            severity failure;

        -- Simultaneous mode change and save
        BTNC <= '1';
        BTNR <= '1';
        tick;

        assert save_request = '0'
            report "ERROR: Save generated during mode change"
            severity failure;

        BTNC <= '0';
        BTNR <= '0';
        tick;

        report "SAVE REQUEST TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 8: LOAD REQUEST TESTS
        ------------------------------------------------

        reset_unit;

        -- EDIT -> LOAD
        BTNL <= '1';
        tick;

        assert load_request = '0'
            report "ERROR: Load generated when entering LOAD"
            severity failure;

        BTNL <= '0';
        tick;

        -- Select slot 5
        for i in 1 to 5 loop
            press_button(BTNU);
        end loop;

        assert selected_slot = 5
            report "ERROR: Wrong load slot"
            severity failure;

        -- Center button in LOAD must not save
        BTNC <= '1';
        tick;

        assert save_request = '0'
            report "ERROR: Save generated in LOAD"
            severity failure;

        assert load_request = '0'
            report "ERROR: Unexpected load request"
            severity failure;

        BTNC <= '0';
        tick;

        -- LOAD -> EDIT
        BTNR <= '1';
        tick;

        assert load_request = '1'
            report "ERROR: Load request not generated"
            severity failure;

        assert save_request = '0'
            report "ERROR: Save active during load"
            severity failure;

        assert selected_slot = 5
            report "ERROR: Wrong slot during load"
            severity failure;

        tick;

        assert load_request = '0'
            report "ERROR: Load request too long"
            severity failure;

        -- Hold right button
        for i in 1 to 4 loop

            tick;

            assert load_request = '0'
                report "ERROR: Repeated load request"
                severity failure;

        end loop;

        BTNR <= '0';
        tick;

        -- EDIT -> LOAD
        press_button(BTNL);

        -- LOAD -> SAVE must not generate load
        BTNL <= '1';
        tick;

        assert load_request = '0'
            report "ERROR: Load generated on LOAD to SAVE"
            severity failure;

        BTNL <= '0';
        tick;

        report "LOAD REQUEST TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 9: MEMORY REQUEST RESET TESTS
        ------------------------------------------------

        reset_unit;

        -- EDIT -> SAVE
        press_button(BTNR);

        BTNC <= '1';
        tick;

        assert save_request = '1'
            report "ERROR: Save request missing before reset"
            severity failure;

        rst <= '1';
        BTNC <= '0';
        tick;

        assert save_request = '0'
            report "ERROR: Save request reset failed"
            severity failure;

        assert load_request = '0'
            report "ERROR: Load request active after reset"
            severity failure;

        rst <= '0';
        tick;

        -- EDIT -> LOAD
        press_button(BTNL);

        -- LOAD -> EDIT
        BTNR <= '1';
        tick;

        assert load_request = '1'
            report "ERROR: Load request missing before reset"
            severity failure;

        rst <= '1';
        BTNR <= '0';
        tick;

        assert load_request = '0'
            report "ERROR: Load request reset failed"
            severity failure;

        assert save_request = '0'
            report "ERROR: Save request active after reset"
            severity failure;

        rst <= '0';
        tick;

        report "MEMORY REQUEST RESET TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 10: PIXEL BOUNDARY TESTS
        ------------------------------------------------

        reset_unit;

        -- First pixel
        draw_pixel(0, 0, x"F00");

        -- Last pixel on first row
        draw_pixel(639, 0, x"F00");

        -- First pixel on last row
        draw_pixel(0, 479, x"F00");

        -- Last pixel
        draw_pixel(639, 479, x"F00");

        assert write_addr = 307199
            report "ERROR: Last pixel address incorrect"
            severity failure;

        report "PIXEL BOUNDARY TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- SECTION 11: SSD CONTROL TESTS
        ------------------------------------------------

        reset_unit;

        -- SSD disabled in EDIT
        assert display_enable = '0'
            report "ERROR: SSD active in EDIT mode"
            severity failure;

        -- EDIT -> SAVE
        press_button(BTNR);

        assert display_enable = '1'
            report "ERROR: SSD disabled in SAVE mode"
            severity failure;

        -- Select next slot
        press_button(BTNU);

        assert selected_slot = 1
            report "ERROR: Wrong SSD slot in SAVE"
            severity failure;

        assert display_enable = '1'
            report "ERROR: SSD disabled during slot selection"
            severity failure;

        -- Confirm save
        BTNC <= '1';
        tick;

        assert save_request = '1'
            report "ERROR: Save request missing"
            severity failure;

        assert display_enable = '1'
            report "ERROR: SSD disabled during save"
            severity failure;

        BTNC <= '0';
        tick;

        -- SAVE -> LOAD
        press_button(BTNR);

        assert display_enable = '1'
            report "ERROR: SSD disabled in LOAD mode"
            severity failure;

        -- Change slot in LOAD
        press_button(BTNU);

        assert selected_slot = 2
            report "ERROR: Wrong SSD slot in LOAD"
            severity failure;

        assert display_enable = '1'
            report "ERROR: SSD disabled in LOAD slot selection"
            severity failure;

        -- LOAD -> EDIT
        BTNR <= '1';
        tick;

        assert load_request = '1'
            report "ERROR: Load request missing"
            severity failure;

        assert display_enable = '0'
            report "ERROR: SSD active after returning to EDIT"
            severity failure;

        BTNR <= '0';
        tick;

        -- EDIT -> LOAD using left button
        press_button(BTNL);

        assert display_enable = '1'
            report "ERROR: SSD disabled after EDIT to LOAD"
            severity failure;

        -- LOAD -> SAVE
        press_button(BTNL);

        assert display_enable = '1'
            report "ERROR: SSD disabled after LOAD to SAVE"
            severity failure;

        -- SAVE -> EDIT
        press_button(BTNL);

        assert display_enable = '0'
            report "ERROR: SSD active after SAVE to EDIT"
            severity failure;

        -- Reset from SAVE
        press_button(BTNR);

        assert display_enable = '1'
            report "ERROR: SSD disabled before reset"
            severity failure;

        rst <= '1';
        tick;

        assert display_enable = '0'
            report "ERROR: SSD not disabled by reset"
            severity failure;

        assert selected_slot = 0
            report "ERROR: SSD slot not reset"
            severity failure;

        rst <= '0';
        tick;

        assert display_enable = '0'
            report "ERROR: SSD active after reset"
            severity failure;

        -- Reset from LOAD
        press_button(BTNL);

        assert display_enable = '1'
            report "ERROR: SSD disabled in LOAD"
            severity failure;

        rst <= '1';
        tick;

        assert display_enable = '0'
            report "ERROR: SSD reset from LOAD failed"
            severity failure;

        rst <= '0';
        tick;

        report "ALL SSD CONTROL TESTS PASSED"
            severity note;

        ------------------------------------------------
        -- FINAL TEST
        ------------------------------------------------

        assert enable = '0'
            report "ERROR: Final IDLE failed"
            severity failure;

        assert load_request = '0'
            report "ERROR: Final load request active"
            severity failure;

        assert save_request = '0'
            report "ERROR: Final save request active"
            severity failure;

        assert display_enable = '0'
            report "ERROR: Final SSD state incorrect"
            severity failure;

        report "ALL CONTROL UNIT TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;