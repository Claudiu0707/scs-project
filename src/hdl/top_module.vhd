library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_module is
    Port (
        CLK100MHZ: in std_logic;
        rst:       in std_logic;

        -- Board buttons
        BTNL: in std_logic;
        BTNR: in std_logic;
        BTNU: in std_logic;
        BTND: in std_logic;
        BTNC: in std_logic;

        -- Mouse inputs
        L: in std_logic;
        R: in std_logic;
        X: in integer range 0 to 639;
        Y: in integer range 0 to 479;

        
        VGA_R:     out std_logic_vector(3 downto 0);
        VGA_G:     out std_logic_vector(3 downto 0);
        VGA_B:     out std_logic_vector(3 downto 0);
        
        VGA_HS:    out std_logic;
        VGA_VS:    out std_logic;
        
         AN:  out std_logic_vector(7 downto 0);
        SEG: out std_logic_vector(6 downto 0);
        DP:  out std_logic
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


begin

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

    control_unit_entity:
    entity WORK.control_unit
    generic map (
        NUM_SLOTS => 8
    )
    port map (
        clk => clk25,
        rst => rst,

        L => L,
        R => R,
        X => X,
        Y => Y,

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



    vga_module_entity: entity WORK.vga_module port map (
        CLK100MHZ => CLK100MHZ,
        
          rst => rst,

        enable => enable,
        write_addr => write_addr,
        color => color,

        CLK25MHZ => clk25,
        
        VGA_R => VGA_R,
        VGA_G => VGA_G,
        VGA_B => VGA_B,
        VGA_HS => VGA_HS,
        VGA_VS => VGA_VS);
        
        
           ssd_controller_entity:
    entity WORK.ssd_controller port map (
        selected_slot => selected_slot,
        display_enable => display_enable,

        AN => AN,
        SEG => SEG,
        DP => DP);

end Structural;
