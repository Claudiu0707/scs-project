library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity button_controller is

    generic (
        DEBOUNCE_CYCLES : positive := 1000000
    );

    Port (
        clk : in std_logic;
        rst : in std_logic;

        -- Physical buttons
        BTNL : in std_logic;
        BTNR : in std_logic;
        BTNU : in std_logic;
        BTND : in std_logic;
        BTNC : in std_logic;

        -- Debounced buttons
        BTNL_db : out std_logic;
        BTNR_db : out std_logic;
        BTNU_db : out std_logic;
        BTND_db : out std_logic;
        BTNC_db : out std_logic
    );

end button_controller;

architecture Behavioral of button_controller is

begin

    DB_LEFT : entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => BTNL,
            button_out => BTNL_db
        );

    DB_RIGHT : entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => BTNR,
            button_out => BTNR_db
        );

    DB_UP : entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => BTNU,
            button_out => BTNU_db
        );

    DB_DOWN : entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => BTND,
            button_out => BTND_db
        );

    DB_CENTER : entity work.debouncer
        generic map (
            DEBOUNCE_CYCLES => DEBOUNCE_CYCLES
        )
        port map (
            clk => clk,
            rst => rst,
            button_in => BTNC,
            button_out => BTNC_db
        );

end Behavioral;