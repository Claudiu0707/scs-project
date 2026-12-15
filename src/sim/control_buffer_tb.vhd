library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity control_buffer_tb is
end control_buffer_tb;

architecture Behavioral of control_buffer_tb is

    constant CLK_PERIOD : time := 40 ns;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    signal clk100 : std_logic := '0';
    signal data_ready : std_logic := '0';
    signal ps2_button_left, ps2_button_right : std_logic := '0';
    signal ps2_x, ps2_y : std_logic_vector(8 downto 0) := (others => '0');
    signal X : integer range 0 to 639;
    signal Y : integer range 0 to 479;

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
    clk100 <= not clk100 after 5 ns;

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
        variable L, R : std_logic := '0';

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        -- Send one PS/2 packet, aligned to the 25 MHz clock.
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

        procedure mouse(px, py : integer; left_btn, right_btn : std_logic) is
            variable dx, dy : integer;
        begin
            -- Split large movements into legal signed 9-bit packets.
            while abs(px-X) > 255 or abs(py-Y) > 255 loop
                dx := px-X;
                dy := Y-py;
                if dx > 255 then dx := 255; elsif dx < -255 then dx := -255; end if;
                if dy > 255 then dy := 255; elsif dy < -255 then dy := -255; end if;
                packet(dx, dy, L, R);
            end loop;
            packet(px-X, Y-py, left_btn, right_btn);
            L := left_btn;
            R := right_btn;
            assert X = px and Y = py report "ERROR: Cursor position" severity failure;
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
                severity failure;

            assert valid_pixel = '1'
                report "Invalid pixel"
                severity failure;
        end procedure;

        procedure draw_pixel(
            px : integer;
            py : integer
        ) is
        begin
            mouse(px, py, '1', '0');

            tick;
            tick;
            tick;

            mouse(X, Y, '0', R);

            tick;
            tick;
        end procedure;

    begin
        rst <= '1';

        tick;
        tick;

        rst <= '0';

        tick;

        assert enable = '0'
            report "Reset failed"
            severity failure;

        report "RESET TEST PASSED"
            severity note;

        check_pixel(0, x"28E");
        check_pixel(307199, x"240");

        report "INITIAL IMAGE TEST PASSED"
            severity note;

    draw_pixel(100, 50);

        check_pixel(32100, x"F00");

        report "RED PIXEL TEST PASSED"
            severity note;

        mouse(101, 50, '1', '0');

        tick;
        tick;
        tick;

        mouse(102, Y, L, R);

        tick;
        tick;
        tick;

        mouse(103, Y, L, R);

        tick;
        tick;
        tick;

        mouse(X, Y, '0', R);

        tick;
        tick;

        check_pixel(32101, x"F00");
        check_pixel(32102, x"F00");
        check_pixel(32103, x"F00");

        report "CONTINUOUS DRAWING TEST PASSED"
            severity note;

        press_button(BTND);

        draw_pixel(104, 50);

        check_pixel(32104, x"E00");

        report "RED INTENSITY TEST PASSED"
            severity note;

        press_button(BTNC);
        press_button(BTNU);

        draw_pixel(105, 50);

        check_pixel(32105, x"E10");

        report "GREEN INTENSITY TEST PASSED"
            severity note;

        press_button(BTNC);
        press_button(BTNU);

        draw_pixel(106, 50);

        check_pixel(32106, x"E11");

        report "BLUE INTENSITY TEST PASSED"
            severity note;

        mouse(100, 50, '0', '1');

        tick;
        tick;
        tick;

        mouse(X, Y, L, '0');

        tick;
        tick;

        check_pixel(32100, x"FFF");

        report "ERASE TEST PASSED"
            severity note;

        draw_pixel(0, 0);

        check_pixel(0, x"E11");

        report "FIRST PIXEL TEST PASSED"
            severity note;

        draw_pixel(639, 479);

        check_pixel(307199, x"E11");

        report "LAST PIXEL TEST PASSED"
            severity note;

        -- EDIT -> SAVE
        press_button(BTNR);

        mouse(100, 50, '1', '0');

        for i in 1 to 5 loop

            tick;

            assert enable = '0'
                report "Writing allowed in SAVE mode"
                severity failure;

        end loop;

        mouse(X, Y, '0', R);

        tick;
        tick;

        -- Pixel must remain white
        check_pixel(32100, x"FFF");

        report "SAVE MODE TEST PASSED"
            severity note;

        -- SAVE -> LOAD
        press_button(BTNR);

        mouse(100, 50, '1', '0');

        for i in 1 to 5 loop

            tick;

            assert enable = '0'
                report "Writing allowed in LOAD mode"
                severity failure;

        end loop;

        mouse(X, Y, '0', R);

        tick;
        tick;

        check_pixel(32100, x"FFF");

        report "LOAD MODE TEST PASSED"
            severity note;

        -- LOAD -> EDIT
        press_button(BTNR);

        draw_pixel(100, 50);

        check_pixel(32100, x"E11");

        report "RETURN TO EDIT TEST PASSED"
            severity note;

        display <= '0';

        tick;

        assert pixel_color = x"000"
            report "Display blanking failed"
            severity failure;

        assert valid_pixel = '0'
            report "Valid pixel must be zero"
            severity failure;

        report "DISPLAY DISABLED TEST PASSED"
            severity note;

        check_pixel(32100, x"E11");

        report "DISPLAY ENABLED TEST PASSED"
            severity note;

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

        draw_pixel(107, 50);

        check_pixel(32107, x"F00");

        report "DEFAULT COLOR TEST PASSED"
            severity note;

        report "ALL 17 CONTROL UNIT + BUFFER TESTS PASSED"
            severity note;

        wait;

    end process;

end Behavioral;