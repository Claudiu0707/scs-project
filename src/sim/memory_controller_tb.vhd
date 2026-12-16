
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity memory_controller_tb is
end memory_controller_tb;

architecture Behavioral of memory_controller_tb is

    constant NUM_PIXELS : integer := 4;
    constant NUM_SLOTS : integer := 8;

    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    signal save_request : std_logic := '0';
    signal load_request : std_logic := '0';

    signal selected_slot : integer range 0 to NUM_SLOTS-1 := 0;
    signal busy : std_logic;

    signal save_read : std_logic;
    signal save_addr : integer range 0 to NUM_PIXELS-1;
    signal save_data : std_logic_vector(11 downto 0)
        := (others => '0');

    signal load_enable : std_logic;
    signal load_addr : integer range 0 to NUM_PIXELS-1;
    signal load_color : std_logic_vector(11 downto 0);

    signal mem_req : std_logic;
    signal mem_write : std_logic;

    signal mem_addr : integer range 0 to
                                      NUM_PIXELS*NUM_SLOTS-1;

    signal mem_wr_data : std_logic_vector(15 downto 0);
    signal mem_ready : std_logic := '1';
    signal mem_rd_valid : std_logic := '0';

    signal mem_rd_data : std_logic_vector(15 downto 0)
        := (others => '0');

    -- Simulated Image Refresh Buffer
    type image_type is array (0 to NUM_PIXELS-1)
        of std_logic_vector(11 downto 0);

    constant IMAGE_1 : image_type :=
        (x"F00", x"0F0", x"00F", x"FFF");

    constant IMAGE_2 : image_type :=
        (x"123", x"456", x"789", x"ABC");

    constant EMPTY_IMAGE : image_type :=
        (others => x"000");

    signal image_mem : image_type := IMAGE_1;

    signal change_image : std_logic := '0';
    signal new_image : image_type := IMAGE_1;

    -- Simulated external memory
    type memory_type is array
        (0 to NUM_PIXELS*NUM_SLOTS-1)
        of std_logic_vector(15 downto 0);

    signal external_mem : memory_type :=
        (others => x"0000");

begin

    -- Clock: 25 MHz
    clk <= not clk after 20 ns;

    DUT: entity WORK.memory_controller
        generic map (
            NUM_PIXELS => NUM_PIXELS,
            NUM_SLOTS => NUM_SLOTS
        )
        port map (
            clk => clk,
            rst => rst,

            save_request => save_request,
            load_request => load_request,
            selected_slot => selected_slot,
            busy => busy,

            save_read => save_read,
            save_addr => save_addr,
            save_data => save_data,

            load_enable => load_enable,
            load_addr => load_addr,
            load_color => load_color,

            mem_req => mem_req,
            mem_write => mem_write,
            mem_addr => mem_addr,
            mem_wr_data => mem_wr_data,

            mem_ready => mem_ready,
            mem_rd_valid => mem_rd_valid,
            mem_rd_data => mem_rd_data
        );

    -- Image Refresh Buffer simulation
    process(clk)
    begin
        if rising_edge(clk) then

            if change_image = '1' then
                image_mem <= new_image;

            elsif load_enable = '1' then
                image_mem(load_addr) <= load_color;

            elsif save_read = '1' then
                save_data <= image_mem(save_addr);

            end if;

        end if;
    end process;

    -- External memory simulation
    process(clk)
    begin
        if rising_edge(clk) then

            mem_rd_valid <= '0';

            if rst = '0' then

                if mem_req = '1' and mem_ready = '1' then

                    if mem_write = '1' then

                        external_mem(mem_addr) <= mem_wr_data;

                    else

                        mem_rd_data <= external_mem(mem_addr);
                        mem_rd_valid <= '1';

                    end if;

                end if;

            end if;

        end if;
    end process;

    -- Tests
    stimulus: process

        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        procedure wait_transfer is
        begin
            wait until busy = '0' for 20 us;

            assert busy = '0'
                report "ERROR: Transfer timeout"
                severity failure;

            tick;
        end procedure;

    begin

        -- TEST 1: Reset
        rst <= '1';
        tick;
        tick;

        rst <= '0';
        tick;

        assert busy = '0'
            report "TEST 1 FAILED"
            severity failure;

        report "TEST 1 PASSED: Reset";

        -- TEST 2: LOAD from an empty slot
        selected_slot <= 0;
        load_request <= '1';
        tick;

        load_request <= '0';
        tick;

        assert busy = '0' and image_mem = IMAGE_1
            report "TEST 2 FAILED"
            severity failure;

        report "TEST 2 PASSED: Empty slot";

        -- TEST 3: SAVE IMAGE_1 in slot 0
        selected_slot <= 0;
        save_request <= '1';
        tick;

        save_request <= '0';

        assert busy = '1'
            report "TEST 3 FAILED: Busy"
            severity failure;

        wait_transfer;

        for i in 0 to NUM_PIXELS-1 loop

            assert external_mem(i) = "0000" & IMAGE_1(i)
                report "TEST 3 FAILED: Incorrect saved pixel"
                severity failure;

        end loop;

        report "TEST 3 PASSED: Save slot 0";

        -- TEST 4: Change current image
        new_image <= IMAGE_2;
        change_image <= '1';
        tick;

        change_image <= '0';
        tick;

        assert image_mem = IMAGE_2
            report "TEST 4 FAILED"
            severity failure;

        report "TEST 4 PASSED: Image changed";

        -- TEST 5: SAVE IMAGE_2 in slot 1
        selected_slot <= 1;
        save_request <= '1';
        tick;

        save_request <= '0';

        wait_transfer;

        for i in 0 to NUM_PIXELS-1 loop

            assert external_mem(NUM_PIXELS+i) =
                   "0000" & IMAGE_2(i)
                report "TEST 5 FAILED"
                severity failure;

        end loop;

        report "TEST 5 PASSED: Save slot 1";

        -- TEST 6: LOAD slot 0
        selected_slot <= 0;
        load_request <= '1';
        tick;

        load_request <= '0';

        wait_transfer;

        assert image_mem = IMAGE_1
            report "TEST 6 FAILED"
            severity failure;

        report "TEST 6 PASSED: Load slot 0";

        -- TEST 7: LOAD slot 1
        selected_slot <= 1;
        load_request <= '1';
        tick;

        load_request <= '0';

        wait_transfer;

        assert image_mem = IMAGE_2
            report "TEST 7 FAILED"
            severity failure;

        report "TEST 7 PASSED: Load slot 1";

        -- TEST 8: Overwrite slot 0
        selected_slot <= 0;
        save_request <= '1';
        tick;

        save_request <= '0';

        wait_transfer;

        for i in 0 to NUM_PIXELS-1 loop

            assert external_mem(i) = "0000" & IMAGE_2(i)
                report "TEST 8 FAILED"
                severity failure;

        end loop;

        report "TEST 8 PASSED: Overwrite slot 0";

        -- TEST 9: Memory not ready
        selected_slot <= 2;
        mem_ready <= '0';

        save_request <= '1';
        tick;

        save_request <= '0';

        tick;
        tick;
        tick;

        assert busy = '1' and mem_req = '1'
               and save_addr = 0
            report "TEST 9 FAILED: Controller did not wait"
            severity failure;

        mem_ready <= '1';

        wait_transfer;

        for i in 0 to NUM_PIXELS-1 loop

            assert external_mem(2*NUM_PIXELS+i) =
                   "0000" & IMAGE_2(i)
                report "TEST 9 FAILED: Incorrect data"
                severity failure;

        end loop;

        report "TEST 9 PASSED: Memory ready handshake";

        -- TEST 10: Slot changes during SAVE
        selected_slot <= 7;
        save_request <= '1';
        tick;

        save_request <= '0';
        selected_slot <= 3;

        wait_transfer;

        for i in 0 to NUM_PIXELS-1 loop

            assert external_mem(7*NUM_PIXELS+i) =
                   "0000" & IMAGE_2(i)
                report "TEST 10 FAILED"
                severity failure;

        end loop;

        report "TEST 10 PASSED: Slot register";

        -- TEST 11: Reset invalidates saved slots
        rst <= '1';
        tick;

        rst <= '0';
        tick;

        new_image <= EMPTY_IMAGE;
        change_image <= '1';
        tick;

        change_image <= '0';
        tick;

        selected_slot <= 0;
        load_request <= '1';
        tick;

        load_request <= '0';
        tick;

        assert busy = '0' and image_mem = EMPTY_IMAGE
            report "TEST 11 FAILED"
            severity failure;

        report "TEST 11 PASSED: Reset slot validity";

        report "ALL MEMORY CONTROLLER TESTS PASSED";

        wait;

    end process;

end Behavioral;
