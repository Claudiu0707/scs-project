library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity control_unit is

    generic (
        NUM_SLOTS : positive := 8
    );

    Port (
        clk : in std_logic;
        rst : in std_logic;

        -- Mouse inputs
        L : in std_logic;
        R : in std_logic;
        X : in integer range 0 to 639;
        Y : in integer range 0 to 479;

        -- Board buttons
        BTNL : in std_logic;
        BTNR : in std_logic;
        BTNU : in std_logic;
        BTND : in std_logic;
        BTNC : in std_logic;

        -- Image buffer outputs
        enable : out std_logic;
        write_addr : out integer range 0 to 307199;
        color : out std_logic_vector(11 downto 0);

        -- Memory slot output
        selected_slot : out integer range 0 to NUM_SLOTS-1;

        -- Memory operation outputs
        load_request : out std_logic;
        save_request : out std_logic;

        -- Seven segment display control
        display_enable : out std_logic
    );

end control_unit;

architecture Behavioral of control_unit is

    -- Operation modes
    type mode_type is (LOAD, EDIT, SAVE);
    signal mode : mode_type := EDIT;

    -- Previous button values
    signal prev_btnl : std_logic := '0';
    signal prev_btnr : std_logic := '0';
    signal prev_btnu : std_logic := '0';
    signal prev_btnd : std_logic := '0';
    signal prev_btnc : std_logic := '0';

    -- Memory slot register
    signal slot_reg : integer range 0 to NUM_SLOTS-1 := 0;

    -- Memory operation registers
    signal load_reg : std_logic := '0';
    signal save_reg : std_logic := '0';

    -- Color selection FSM
    type channel_type is (RED, GREEN, BLUE);
    signal channel : channel_type := RED;

    -- RGB registers
    signal red_value : unsigned(3 downto 0) := "1111";
    signal green_value : unsigned(3 downto 0) := "0000";
    signal blue_value : unsigned(3 downto 0) := "0000";

    signal selected_color : std_logic_vector(11 downto 0);

    -- Pixel FSM
    type state_type is (IDLE, WRITE_PIXEL, WAIT_CHANGE);
    signal state : state_type := IDLE;

    signal saved_x : integer range 0 to 639 := 0;
    signal saved_y : integer range 0 to 479 := 0;

    signal saved_color : std_logic_vector(11 downto 0)
                         := x"000";

    signal current_color : std_logic_vector(11 downto 0);

begin

    -- RGB color
    selected_color <= std_logic_vector(
                      red_value & green_value & blue_value);

    -- Left click draws, right click erases
    current_color <= selected_color when L = '1'
                     else x"FFF";

    -- Operation mode FSM
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then

                mode <= EDIT;
                prev_btnl <= '0';
                prev_btnr <= '0';

            else

                prev_btnl <= BTNL;
                prev_btnr <= BTNR;

                if BTNR = '1' and prev_btnr = '0' then

                    case mode is

                        when LOAD =>
                            mode <= EDIT;

                        when EDIT =>
                            mode <= SAVE;

                        when SAVE =>
                            mode <= LOAD;

                    end case;

                elsif BTNL = '1' and prev_btnl = '0' then

                    case mode is

                        when LOAD =>
                            mode <= SAVE;

                        when EDIT =>
                            mode <= LOAD;

                        when SAVE =>
                            mode <= EDIT;

                    end case;

                end if;
            end if;
        end if;
    end process;

    -- Color selection FSM
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                channel <= RED;

                red_value <= "1111";
                green_value <= "0000";
                blue_value <= "0000";

                prev_btnu <= '0';
                prev_btnd <= '0';
                prev_btnc <= '0';

            else

                prev_btnu <= BTNU;
                prev_btnd <= BTND;
                prev_btnc <= BTNC;

                if mode = EDIT then

                    -- Select next RGB channel
                    if BTNC = '1' and prev_btnc = '0' then

                        case channel is

                            when RED =>
                                channel <= GREEN;

                            when GREEN =>
                                channel <= BLUE;

                            when BLUE =>
                                channel <= RED;

                        end case;

                    -- Increase intensity
                    elsif BTNU = '1' and prev_btnu = '0' then

                        case channel is

                            when RED =>
                                if red_value < 15 then
                                    red_value <= red_value + 1;
                                end if;

                            when GREEN =>
                                if green_value < 15 then
                                    green_value <= green_value + 1;
                                end if;

                            when BLUE =>
                                if blue_value < 15 then
                                    blue_value <= blue_value + 1;
                                end if;

                        end case;

                    -- Decrease intensity
                    elsif BTND = '1' and prev_btnd = '0' then

                        case channel is

                            when RED =>
                                if red_value > 0 then
                                    red_value <= red_value - 1;
                                end if;

                            when GREEN =>
                                if green_value > 0 then
                                    green_value <= green_value - 1;
                                end if;

                            when BLUE =>
                                if blue_value > 0 then
                                    blue_value <= blue_value - 1;
                                end if;

                        end case;

                    end if;

                end if;
            end if;
        end if;
    end process;

    -- Memory slot selection
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                slot_reg <= 0;

            elsif mode = LOAD or mode = SAVE then

                -- Next memory slot
                if BTNU = '1' and prev_btnu = '0' then

                    if slot_reg = NUM_SLOTS-1 then
                        slot_reg <= 0;
                    else
                        slot_reg <= slot_reg + 1;
                    end if;

                -- Previous memory slot
                elsif BTND = '1' and prev_btnd = '0' then

                    if slot_reg = 0 then
                        slot_reg <= NUM_SLOTS-1;
                    else
                        slot_reg <= slot_reg - 1;
                    end if;

                end if;

            end if;
        end if;
    end process;

    -- Memory operation control
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                load_reg <= '0';
                save_reg <= '0';

            else

                -- Default: no memory operation
                load_reg <= '0';
                save_reg <= '0';

                -- LOAD -> EDIT
                if mode = LOAD then

                    if BTNR = '1' and prev_btnr = '0' then

                        load_reg <= '1';

                    end if;

                -- Confirm saving
                elsif mode = SAVE then

                    if BTNC = '1' and prev_btnc = '0' then

                        -- Do not save while changing mode
                        if not (BTNR = '1' and prev_btnr = '0')
                           and not (BTNL = '1' and prev_btnl = '0') then

                            save_reg <= '1';

                        end if;

                    end if;

                end if;

            end if;
        end if;
    end process;

    -- Pixel FSM
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;
                saved_x <= 0;
                saved_y <= 0;
                saved_color <= x"000";

            elsif mode /= EDIT then

                state <= IDLE;

            else
                case state is

                    when IDLE =>

                        if L = '1' or R = '1' then

                            saved_x <= X;
                            saved_y <= Y;
                            saved_color <= current_color;

                            state <= WRITE_PIXEL;

                        end if;

                    when WRITE_PIXEL =>

                        state <= WAIT_CHANGE;

                    when WAIT_CHANGE =>

                        if L = '0' and R = '0' then

                            state <= IDLE;

                        elsif X /= saved_x or
                              Y /= saved_y or
                              current_color /= saved_color then

                            saved_x <= X;
                            saved_y <= Y;
                            saved_color <= current_color;

                            state <= WRITE_PIXEL;

                        end if;

                end case;
            end if;
        end if;
    end process;

    -- Memory address
    write_addr <= saved_y * 640 + saved_x;

    -- Pixel color
    color <= saved_color;

    -- Selected memory slot
    selected_slot <= slot_reg;

    -- Memory operation outputs
    load_request <= load_reg;
    save_request <= save_reg;

    -- Writing only in EDIT mode
    enable <= '1' when state = WRITE_PIXEL
                       and mode = EDIT
                       and rst = '0'
              else '0';

    -- Seven segment display enable
    display_enable <= '1' when (mode = LOAD or mode = SAVE)
                               and rst = '0'
                      else '0';

end Behavioral;