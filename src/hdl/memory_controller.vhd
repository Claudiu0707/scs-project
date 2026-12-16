
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity memory_controller is
    generic (
        NUM_PIXELS : integer := 307200;
        NUM_SLOTS  : integer := 8
    );
    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Control Unit
        save_request : in std_logic;
        load_request : in std_logic;
        selected_slot : in integer range 0 to NUM_SLOTS-1;
        busy : out std_logic;

        -- Image Refresh Buffer - SAVE
        save_read : out std_logic;
        save_addr : out integer range 0 to NUM_PIXELS-1;
        save_data : in std_logic_vector(11 downto 0);

        -- Image Refresh Buffer - LOAD
        load_enable : out std_logic;
        load_addr : out integer range 0 to NUM_PIXELS-1;
        load_color : out std_logic_vector(11 downto 0);

        -- Logical memory interface
        mem_req : out std_logic;
        mem_write : out std_logic;
        mem_addr : out integer range 0 to
                                  NUM_PIXELS*NUM_SLOTS-1;
        mem_wr_data : out std_logic_vector(15 downto 0);

        mem_ready : in std_logic;
        mem_rd_valid : in std_logic;
        mem_rd_data : in std_logic_vector(15 downto 0)
    );
end memory_controller;

architecture Behavioral of memory_controller is

    type state_type is (
        IDLE,
        SAVE_READ_PIXEL,
        SAVE_WRITE_MEMORY,
        LOAD_READ_MEMORY,
        LOAD_WAIT_DATA,
        LOAD_WRITE_PIXEL
    );

    signal state : state_type := IDLE;

    signal pixel_counter : integer range 0 to NUM_PIXELS-1 := 0;
    signal slot_reg : integer range 0 to NUM_SLOTS-1 := 0;

    signal valid_slots : std_logic_vector(NUM_SLOTS-1 downto 0)
        := (others => '0');

    signal load_data_reg : std_logic_vector(11 downto 0)
        := (others => '0');

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then

                state <= IDLE;
                pixel_counter <= 0;
                slot_reg <= 0;
                valid_slots <= (others => '0');
                load_data_reg <= (others => '0');

            else

                case state is

                    when IDLE =>

                        pixel_counter <= 0;

                        if save_request = '1' then

                            slot_reg <= selected_slot;
                            valid_slots(selected_slot) <= '0';
                            state <= SAVE_READ_PIXEL;

                        elsif load_request = '1' then

                            if valid_slots(selected_slot) = '1' then
                                slot_reg <= selected_slot;
                                state <= LOAD_READ_MEMORY;
                            end if;

                        end if;

                    when SAVE_READ_PIXEL =>

                        state <= SAVE_WRITE_MEMORY;

                    when SAVE_WRITE_MEMORY =>

                        if mem_ready = '1' then

                            if pixel_counter = NUM_PIXELS-1 then

                                valid_slots(slot_reg) <= '1';
                                state <= IDLE;

                            else

                                pixel_counter <= pixel_counter + 1;
                                state <= SAVE_READ_PIXEL;

                            end if;

                        end if;

                    when LOAD_READ_MEMORY =>

                        if mem_ready = '1' then

                            if mem_rd_valid = '1' then
                                load_data_reg <= mem_rd_data(11 downto 0);
                                state <= LOAD_WRITE_PIXEL;
                            else
                                state <= LOAD_WAIT_DATA;
                            end if;

                        end if;

                    when LOAD_WAIT_DATA =>

                        if mem_rd_valid = '1' then

                            load_data_reg <= mem_rd_data(11 downto 0);
                            state <= LOAD_WRITE_PIXEL;

                        end if;

                    when LOAD_WRITE_PIXEL =>

                        if pixel_counter = NUM_PIXELS-1 then

                            state <= IDLE;

                        else

                            pixel_counter <= pixel_counter + 1;
                            state <= LOAD_READ_MEMORY;

                        end if;

                end case;

            end if;
        end if;
    end process;

    -- Controller status
    busy <= '1' when state /= IDLE and rst = '0'
                else '0';

    -- SAVE interface
    save_read <= '1' when state = SAVE_READ_PIXEL
                         and rst = '0'
                     else '0';

    save_addr <= pixel_counter;

    -- LOAD interface
    load_enable <= '1' when state = LOAD_WRITE_PIXEL
                           and rst = '0'
                       else '0';

    load_addr <= pixel_counter;
    load_color <= load_data_reg;

    -- Memory interface
    mem_req <= '1' when
                   (state = SAVE_WRITE_MEMORY or
                    state = LOAD_READ_MEMORY)
                   and rst = '0'
               else '0';

    mem_write <= '1' when state = SAVE_WRITE_MEMORY
                     else '0';

    mem_addr <= slot_reg * NUM_PIXELS + pixel_counter;

    mem_wr_data <= "0000" & save_data;

end Behavioral;
