library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity vga_module is
    Port (
        CLK100MHZ: in std_logic;
        rst:       in std_logic;

        -- Control Unit inputs
        enable:     in std_logic;
        write_addr: in integer range 0 to 307199;
        color:      in std_logic_vector(11 downto 0);
        
        cursor_x: in integer range 0 to 639;
        cursor_y: in integer range 0 to 479;
        
        save_read: in std_logic := '0';
        save_addr: in integer range 0 to 307199 := 0;
        save_data: out std_logic_vector(11 downto 0);
        
        -- Pixel clock output
        CLK25MHZ:   out std_logic;

        VGA_R:     out std_logic_vector(3 downto 0);
        VGA_G:     out std_logic_vector(3 downto 0);
        VGA_B:     out std_logic_vector(3 downto 0);

        VGA_HS:    out std_logic;
        VGA_VS:    out std_logic);
end vga_module;

architecture Behavioral of vga_module is
signal clk25:   std_logic;

signal display: std_logic;
signal valid_pixel: std_logic := '0';

signal pixel_color: std_logic_vector(11 downto 0) := (others => '0'); 
signal read_addr:  integer range 0 to 307199;

constant CURSOR_W : integer := 11;
constant CURSOR_H : integer := 19;

type cursor_rom_t is array (0 to CURSOR_H - 1) of string(1 to CURSOR_W);
constant CURSOR_MASK : cursor_rom_t := (
    "B..........",
    "BB.........",
    "BWB........",
    "BWWB.......",
    "BWWWB......",
    "BWWWWB.....",
    "BWWWWWB....",
    "BWWWWWWB...",
    "BWWWWWWWB..",
    "BWWWWWWWWB.",
    "BWWWWWWWWWB",
    "BWWWWWWBBBB",
    "BWWWBWWB...",
    "BWWBBWWB...",
    "BWB..BWWB..",
    "BB...BWWB..",
    "B.....BWWB.",
    "......BWWB.",
    ".......BB.."
);

signal pixel_x : integer range 0 to 639 := 0;
signal pixel_y : integer range 0 to 479 := 0;

begin    
    clk_divider_entity: 
    entity WORK.clk25_divider port map (
        clk_in  => CLK100MHZ,
        clk_out => clk25
    );
 
    vga_controller_entity: 
    entity WORK.vga_controller port map (
        clk => clk25,
        rst => rst,
        hsync => VGA_HS,
        vsync => VGA_VS,
        display => display,
        read_addr => read_addr); 
    
    image_refresh_buffer_entity:
    entity WORK.image_refresh_buffer port map (
        clk         => clk25,
        read_addr   => read_addr,
        enable      => enable,
        write_addr  => write_addr,
        color       => color,
        display     => display,
        pixel_color => pixel_color,
        valid_pixel => valid_pixel,
        save_read   => save_read,
        save_addr   => save_addr,
        save_data   => save_data);  
        
    CLK25MHZ <= clk25;
  
    process(clk25)
    begin
        if rising_edge(clk25) then
            pixel_y <= read_addr / 640;
            pixel_x <= read_addr mod 640;
        end if;
    end process;
  
    process(pixel_x, pixel_y, cursor_x, cursor_y, pixel_color)
        variable dx, dy    : integer;
        variable final_pixel_color : std_logic_vector(11 downto 0);
    begin
        final_pixel_color := pixel_color;
        
        dx := pixel_x - cursor_x;
        dy := pixel_y - cursor_y;
        
        if (dx >= 0) and (dx < CURSOR_W) and (dy >= 0) and (dy < CURSOR_H) then
            case CURSOR_MASK(dy)(dx + 1) is
                when 'B'    => final_pixel_color := x"000";
                when 'W'    => final_pixel_color := x"FFF";
                when others => null;
            end case;
        end if;
        
        VGA_R <= final_pixel_color(11 downto 8);
        VGA_G <= final_pixel_color(7  downto 4);
        VGA_B <= final_pixel_color(3  downto 0);
    end process;
end Behavioral;
