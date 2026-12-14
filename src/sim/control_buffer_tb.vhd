library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity control_buffer_tb is
end control_buffer_tb;

architecture Behavioral of control_buffer_tb is

    constant CLK_PERIOD : time := 20 ns;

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

    -- Control Unit outputs
    signal enable : std_logic;
    signal write_addr : integer range 0 to 307199;
    signal color : std_logic_vector(11 downto 0);

    -- Image Refresh Buffer
    signal read_addr : integer range 0 to 307199 := 0;
    signal display : std_logic := '1';

    signal pixel_color : std_logic_vector(11 downto 0);
    signal valid_pixel : std_logic;

begin

    clk <= not clk after CLK_PERIOD / 2;

    -- Control Unit
    CU : entity work.control_unit
        generic map (
            NUM_SLOTS => 8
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

            selected_slot => open,
            load_request => open,
            save_request => open,
            display_enable => open
        );

    -- Image Refresh Buffer
    BUFFER_INST : entity work.image_refresh_buffer
        port map (
            clk => clk,
            read_addr => read_addr,
            enable => enable,
            write_addr => write_addr,
            color => color,
            display => display,
            pixel_color => pixel_color,
            valid_pixel => valid_pixel
        );

    -- Test process
    process

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        procedure press_button(
            signal btn : out std_logic
        ) is
        begin
            btn <= '1';
            tick;

            btn <= '0';
            tick;
        end procedure;

        procedure check_pixel(
            addr : integer;
            expected : std_logic_vector(11 downto 0)
        ) is
        begin
            read_addr <= addr;
            display <= '1';

            tick;

            assert pixel_color = expected
                report "Incorrect pixel at address "
                       & integer'image(addr)
                severity error;

            assert valid_pixel = '1'
                report "Invalid pixel"
                severity error;
        end procedure;

        procedure draw_pixel(
            px : integer;
            py : integer
        ) is
        begin
            X <= px;
            Y <= py;
            L <= '1';

            tick;
            tick;
            tick;

            L <= '0';

            tick;
            tick;
        end procedure;

    begin

        ------------------------------------------------
        -- TEST 1: RESET
        ------------------------------------------------

        rst <= '1';

        tick;
        tick;

        rst <= '0';

        tick;

        assert enable = '0'
            report "Reset failed"
            severity error;

        report "RESET TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 2: INITIAL IMAGE
        ------------------------------------------------

        check_pixel(0, x"28E");
        check_pixel(307199, x"240");

        report "INITIAL IMAGE TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 3: DRAW RED PIXEL
        ------------------------------------------------

        draw_pixel(100, 50);

        check_pixel(32100, x"F00");

        report "RED PIXEL TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 4: CONTINUOUS DRAWING
        ------------------------------------------------

        X <= 101;
        Y <= 50;
        L <= '1';

        tick;
        tick;
        tick;

        X <= 102;

        tick;
        tick;
        tick;

        X <= 103;

        tick;
        tick;
        tick;

        L <= '0';

        tick;
        tick;

        check_pixel(32101, x"F00");
        check_pixel(32102, x"F00");
        check_pixel(32103, x"F00");

        report "CONTINUOUS DRAWING TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 5: CHANGE RED INTENSITY
        ------------------------------------------------

        press_button(BTND);

        draw_pixel(104, 50);

        check_pixel(32104, x"E00");

        report "RED INTENSITY TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 6: CHANGE GREEN INTENSITY
        ------------------------------------------------

        press_button(BTNC);
        press_button(BTNU);

        draw_pixel(105, 50);

        check_pixel(32105, x"E10");

        report "GREEN INTENSITY TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 7: CHANGE BLUE INTENSITY
        ------------------------------------------------

        press_button(BTNC);
        press_button(BTNU);

        draw_pixel(106, 50);

        check_pixel(32106, x"E11");

        report "BLUE INTENSITY TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 8: ERASE PIXEL
        ------------------------------------------------

        X <= 100;
        Y <= 50;

        R <= '1';

        tick;
        tick;
        tick;

        R <= '0';

        tick;
        tick;

        check_pixel(32100, x"FFF");

        report "ERASE TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 9: DRAW FIRST PIXEL
        ------------------------------------------------

        draw_pixel(0, 0);

        check_pixel(0, x"E11");

        report "FIRST PIXEL TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 10: DRAW LAST PIXEL
        ------------------------------------------------

        draw_pixel(639, 479);

        check_pixel(307199, x"E11");

        report "LAST PIXEL TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 11: SAVE MODE
        ------------------------------------------------

        -- EDIT -> SAVE
        press_button(BTNR);

        X <= 100;
        Y <= 50;

        L <= '1';

        for i in 1 to 5 loop

            tick;

            assert enable = '0'
                report "Writing allowed in SAVE mode"
                severity error;

        end loop;

        L <= '0';

        tick;
        tick;

        -- Pixel must remain white
        check_pixel(32100, x"FFF");

        report "SAVE MODE TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 12: LOAD MODE
        ------------------------------------------------

        -- SAVE -> LOAD
        press_button(BTNR);

        X <= 100;
        Y <= 50;

        L <= '1';

        for i in 1 to 5 loop

            tick;

            assert enable = '0'
                report "Writing allowed in LOAD mode"
                severity error;

        end loop;

        L <= '0';

        tick;
        tick;

        check_pixel(32100, x"FFF");

        report "LOAD MODE TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 13: RETURN TO EDIT MODE
        ------------------------------------------------

        -- LOAD -> EDIT
        press_button(BTNR);

        draw_pixel(100, 50);

        check_pixel(32100, x"E11");

        report "RETURN TO EDIT TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 14: DISPLAY DISABLED
        ------------------------------------------------

        display <= '0';

        tick;

        assert pixel_color = x"000"
            report "Display blanking failed"
            severity error;

        assert valid_pixel = '0'
            report "Valid pixel must be zero"
            severity error;

        report "DISPLAY DISABLED TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 15: DISPLAY RE-ENABLED
        ------------------------------------------------

        check_pixel(32100, x"E11");

        report "DISPLAY ENABLED TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 16: MEMORY CONTENT AFTER RESET
        ------------------------------------------------

        rst <= '1';

        tick;
        tick;

        rst <= '0';

        tick;

        -- Control Unit reset must not erase the RAM
        check_pixel(32100, x"E11");
        check_pixel(0, x"E11");
        check_pixel(307199, x"E11");

        report "MEMORY RETENTION TEST PASSED"
            severity note;

        ------------------------------------------------
        -- TEST 17: DEFAULT COLOR AFTER RESET
        ------------------------------------------------

        draw_pixel(107, 50);

        check_pixel(32107, x"F00");

        report "DEFAULT COLOR TEST PASSED"
            severity note;

        ------------------------------------------------
        -- END OF TESTS
        ------------------------------------------------

        report "ALL 17 CONTROL UNIT + BUFFER TESTS COMPLETED"
            severity note;

        wait;

    end process;

end Behavioral;