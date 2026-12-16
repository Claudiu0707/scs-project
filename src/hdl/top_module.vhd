library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_module is
    Port (
        CLK100MHZ: in std_logic;
        rst: in std_logic;

        -- Board buttons
        BTNL: in std_logic;
        BTNR: in std_logic;
        BTNU: in std_logic;
        BTND: in std_logic;
        BTNC: in std_logic;

        -- PS2 mouse
        ps2c: inout std_logic;
        ps2d: inout std_logic;

        -- VGA outputs
        VGA_R: out std_logic_vector(3 downto 0);
        VGA_G: out std_logic_vector(3 downto 0);
        VGA_B: out std_logic_vector(3 downto 0);

        VGA_HS: out std_logic;
        VGA_VS: out std_logic;

        -- Seven segment display
        AN: out std_logic_vector(7 downto 0);
        SEG: out std_logic_vector(6 downto 0);
        DP: out std_logic
    );
end top_module;

architecture Structural of top_module is

    signal clk25: std_logic;

    -- Debounced buttons
    signal BTNL_db: std_logic;
    signal BTNR_db: std_logic;
    signal BTNU_db: std_logic;
    signal BTND_db: std_logic;
    signal BTNC_db: std_logic;

    -- PS2 mouse signals
    signal data_ready: std_logic;
    signal ps2_button_left: std_logic;
    signal ps2_button_right: std_logic;
    signal ps2_x: std_logic_vector(8 downto 0);
    signal ps2_y: std_logic_vector(8 downto 0);

    -- Image buffer signals
    signal enable: std_logic;
    signal write_addr: integer range 0 to 307199;
    signal color: std_logic_vector(11 downto 0);

    -- Memory operation signals
    signal selected_slot: integer range 0 to 7;
    signal load_request: std_logic;
    signal save_request: std_logic;

    -- SSD control
    signal display_enable: std_logic;

    -- Cursor position
    signal cursor_x: integer range 0 to 639;
    signal cursor_y: integer range 0 to 479;
    
    -- Memory Controller status
signal busy : std_logic;

-- SAVE interface
signal save_read : std_logic;
signal save_addr : integer range 0 to 307199;
signal save_data : std_logic_vector(11 downto 0);

-- LOAD interface
signal load_enable : std_logic;
signal load_addr : integer range 0 to 307199;
signal load_color : std_logic_vector(11 downto 0);

-- Multiplexer outputs
signal buffer_enable : std_logic;
signal buffer_addr : integer range 0 to 307199;
signal buffer_color : std_logic_vector(11 downto 0);

-- Logical memory interface
signal mem_req : std_logic;
signal mem_write : std_logic;
signal mem_addr : integer range 0 to 2457599;
signal mem_wr_data : std_logic_vector(15 downto 0);

signal mem_ready : std_logic := '0';
signal mem_rd_valid : std_logic := '0';
signal mem_rd_data : std_logic_vector(15 downto 0)
    := (others => '0');

begin

      buffer_enable <= load_enable when busy = '1'
                     else enable when save_request = '0'
                                      and load_request = '0'
                     else '0';

    buffer_addr <= load_addr when busy = '1'
                   else write_addr;

    buffer_color <= load_color when busy = '1'
                    else color;


    button_controller_entity:
    entity WORK.button_controller
    generic map (
        DEBOUNCE_CYCLES => 250000
    )
    port map (
        clk => clk25,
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

    ps2_controller_entity:
    entity WORK.ps2_controller
    port map (
        clk => CLK100MHZ,
        rst => rst,

        ps2c => ps2c,
        ps2d => ps2d,

        data_ready => data_ready,
        ps2_button_left => ps2_button_left,
        ps2_button_right => ps2_button_right,
        ps2_x => ps2_x,
        ps2_y => ps2_y
    );

    control_unit_entity:
    entity WORK.control_unit
    generic map (
        NUM_SLOTS => 8
    )
    port map (
        clk => clk25,
        clk100 => CLK100MHZ,
        rst => rst,

        data_ready => data_ready,
        ps2_button_left => ps2_button_left,
        ps2_button_right => ps2_button_right,
        ps2_x => ps2_x,
        ps2_y => ps2_y,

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

        display_enable => display_enable,

        cursor_x => cursor_x,
        cursor_y => cursor_y,
        
        busy => busy
    );
    
    
    memory_controller_entity:
entity WORK.memory_controller
generic map (
    NUM_PIXELS => 307200,
    NUM_SLOTS => 8
)
port map (
    clk => clk25,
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
    mem_rd_data => mem_rd_data);

    vga_module_entity:
    entity WORK.vga_module
    port map (
        CLK100MHZ => CLK100MHZ,
        rst => rst,

        enable => buffer_enable,
        write_addr => buffer_addr,
        color => buffer_color,

        cursor_x => cursor_x,
        cursor_y => cursor_y,
        
        save_read => save_read,
        save_addr => save_addr,
        save_data => save_data,

        CLK25MHZ => clk25,

        VGA_R => VGA_R,
        VGA_G => VGA_G,
        VGA_B => VGA_B,
        VGA_HS => VGA_HS,
        VGA_VS => VGA_VS
    );

    ssd_controller_entity:
    entity WORK.ssd_controller
    port map (
        selected_slot => selected_slot,
        display_enable => display_enable,

        AN => AN,
        SEG => SEG,
        DP => DP
    );

end Structural;