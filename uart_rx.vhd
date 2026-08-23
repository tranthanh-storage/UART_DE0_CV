library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_rx is
    generic (
        CLK_FREQ  : integer := 50_000_000;
        BAUD_RATE : integer := 115_200
    );

    port (
        clk       : in  std_logic;
        reset_n   : in  std_logic;

        rx        : in  std_logic;

        data_out  : out std_logic_vector(7 downto 0);
        busy      : out std_logic;
        done      : out std_logic
    );

end entity uart_rx;


architecture rtl of uart_rx is

    constant CLKS_PER_BIT : integer := CLK_FREQ / BAUD_RATE;


    type state_type is (
        IDLE,
        START_BIT,
        DATA_BITS,
        STOP_BIT,
        CLEANUP
    );

    signal state : state_type := IDLE;


    signal clk_count :
        integer range 0 to CLKS_PER_BIT - 1 := 0;

    signal bit_index :
        integer range 0 to 7 := 0;


    signal data_reg :
        std_logic_vector(7 downto 0) := (others => '0');


    signal busy_reg :
        std_logic := '0';

    signal done_reg :
        std_logic := '0';


    ------------------------------------------------------------
    -- Two-stage synchronizer
    ------------------------------------------------------------
    signal rx_meta :
        std_logic := '1';

    signal rx_sync :
        std_logic := '1';

begin

    data_out <= data_reg;

    busy <= busy_reg;
    done <= done_reg;


    ------------------------------------------------------------
    -- Synchronize external asynchronous RX signal
    ------------------------------------------------------------
    process(clk)
    begin

        if rising_edge(clk) then

            rx_meta <= rx;
            rx_sync <= rx_meta;

        end if;

    end process;


    ------------------------------------------------------------
    -- UART receiver
    ------------------------------------------------------------
    process(clk, reset_n)
    begin

        if reset_n = '0' then

            state      <= IDLE;

            clk_count  <= 0;
            bit_index  <= 0;

            data_reg   <= (others => '0');

            busy_reg   <= '0';
            done_reg   <= '0';


        elsif rising_edge(clk) then

            -- done is normally LOW
            done_reg <= '0';


            case state is


                --------------------------------------------------
                -- IDLE
                --------------------------------------------------
                when IDLE =>

                    busy_reg <= '0';

                    clk_count <= 0;
                    bit_index <= 0;


                    -- UART idle = HIGH.
                    -- LOW could indicate a start bit.
                    if rx_sync = '0' then

                        busy_reg <= '1';

                        state <= START_BIT;

                    end if;


                --------------------------------------------------
                -- START BIT
                --------------------------------------------------
                when START_BIT =>

                    busy_reg <= '1';


                    -- Move to middle of start bit
                    if clk_count = (CLKS_PER_BIT - 1) / 2 then

                        clk_count <= 0;


                        -- Confirm RX is still LOW.
                        -- If not, it was probably noise.
                        if rx_sync = '0' then

                            state <= DATA_BITS;

                        else

                            state <= IDLE;

                        end if;


                    else

                        clk_count <= clk_count + 1;

                    end if;


                --------------------------------------------------
                -- DATA BITS
                --------------------------------------------------
                when DATA_BITS =>

                    busy_reg <= '1';


                    if clk_count = CLKS_PER_BIT - 1 then

                        clk_count <= 0;


                        -- UART sends least-significant bit first
                        data_reg(bit_index) <= rx_sync;


                        if bit_index = 7 then

                            bit_index <= 0;

                            state <= STOP_BIT;

                        else

                            bit_index <= bit_index + 1;

                        end if;


                    else

                        clk_count <= clk_count + 1;

                    end if;


                --------------------------------------------------
                -- STOP BIT
                --------------------------------------------------
                when STOP_BIT =>

                    busy_reg <= '1';


                    if clk_count = CLKS_PER_BIT - 1 then

                        clk_count <= 0;

                        state <= CLEANUP;

                    else

                        clk_count <= clk_count + 1;

                    end if;


                --------------------------------------------------
                -- FINISHED
                --------------------------------------------------
                when CLEANUP =>

                    busy_reg <= '0';

                    done_reg <= '1';

                    state <= IDLE;


            end case;

        end if;

    end process;

end architecture rtl;