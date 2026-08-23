library ieee;
use ieee.std_logic_1164.all;

entity uart_echo is
    port (
        CLOCK_50 : in  std_logic;
        KEY0     : in  std_logic;

        UART_RX  : in  std_logic;
        UART_TX  : out std_logic;

        LEDR     : out std_logic_vector(9 downto 0)
    );
end entity uart_echo;


architecture rtl of uart_echo is

    --------------------------------------------------
    -- RX signals
    --------------------------------------------------
    signal rx_data : std_logic_vector(7 downto 0);
    signal rx_busy : std_logic;
    signal rx_done : std_logic;


    --------------------------------------------------
    -- TX signals
    --------------------------------------------------
    signal tx_start : std_logic := '0';
    signal tx_busy  : std_logic;
    signal tx_done  : std_logic;

    signal tx_data  : std_logic_vector(7 downto 0)
                    := (others => '0');


    --------------------------------------------------
    -- Indicator
    --------------------------------------------------
    signal receive_toggle : std_logic := '0';

begin


    --------------------------------------------------
    -- UART RX
    --------------------------------------------------
    U_RX : entity work.uart_rx

        generic map (
            CLK_FREQ  => 50_000_000,
            BAUD_RATE => 115_200
        )

        port map (
            clk      => CLOCK_50,
            reset_n  => KEY0,

            rx       => UART_RX,

            data_out => rx_data,
            busy     => rx_busy,
            done     => rx_done
        );


    --------------------------------------------------
    -- UART TX
    --------------------------------------------------
    U_TX : entity work.uart_tx

        generic map (
            CLK_FREQ  => 50_000_000,
            BAUD_RATE => 115_200
        )

        port map (
            clk       => CLOCK_50,
            reset_n   => KEY0,

            tx_start  => tx_start,
            data_in   => tx_data,

            tx        => UART_TX,
            busy      => tx_busy,
            done      => tx_done
        );


    --------------------------------------------------
    -- Echo controller
    --------------------------------------------------
    process(CLOCK_50, KEY0)
    begin

        if KEY0 = '0' then

            tx_start <= '0';
            tx_data  <= (others => '0');

            receive_toggle <= '0';


        elsif rising_edge(CLOCK_50) then

            -- tx_start should normally be LOW
            tx_start <= '0';


            --------------------------------------------------
            -- New byte received
            --------------------------------------------------
            if rx_done = '1' then

                -- Save received byte
                tx_data <= rx_data;

                -- Send it back
                if tx_busy = '0' then
                    tx_start <= '1';
                end if;

                receive_toggle <= not receive_toggle;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- LEDs
    --------------------------------------------------

    -- Display last received byte
    LEDR(7 downto 0) <= rx_data;

    -- Toggle after each received character
    LEDR(8) <= receive_toggle;

    -- TX busy indicator
    LEDR(9) <= tx_busy;


end architecture rtl;