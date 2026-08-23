library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_tx is
    generic (
        CLK_FREQ  : integer := 50_000_000;
        BAUD_RATE : integer := 115_200
    );

    port (
        clk       : in  std_logic;
        reset_n   : in  std_logic;

        tx_start  : in  std_logic;
        data_in   : in  std_logic_vector(7 downto 0);

        tx        : out std_logic;
        busy      : out std_logic;
        done      : out std_logic
    );
end entity uart_tx;


architecture rtl of uart_tx is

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

    signal tx_reg :
        std_logic := '1';

    signal busy_reg :
        std_logic := '0';

    signal done_reg :
        std_logic := '0';

begin

    tx   <= tx_reg;
    busy <= busy_reg;
    done <= done_reg;


    process(clk, reset_n)
    begin

        if reset_n = '0' then

            state      <= IDLE;
            clk_count  <= 0;
            bit_index  <= 0;

            data_reg   <= (others => '0');

            tx_reg     <= '1';
            busy_reg   <= '0';
            done_reg   <= '0';


        elsif rising_edge(clk) then

            -- done is normally LOW.
            -- It goes HIGH for one clock cycle after transmission.
            done_reg <= '0';


            case state is

                --------------------------------------------------
                -- IDLE
                --------------------------------------------------
                when IDLE =>

                    tx_reg    <= '1';
                    busy_reg  <= '0';

                    clk_count <= 0;
                    bit_index <= 0;

                    if tx_start = '1' then

                        -- Store the byte so data_in may change later
                        data_reg <= data_in;

                        busy_reg <= '1';

                        state <= START_BIT;

                    end if;


                --------------------------------------------------
                -- START BIT
                --------------------------------------------------
                when START_BIT =>

                    tx_reg   <= '0';
                    busy_reg <= '1';

                    if clk_count = CLKS_PER_BIT - 1 then

                        clk_count <= 0;

                        state <= DATA_BITS;

                    else

                        clk_count <= clk_count + 1;

                    end if;


                --------------------------------------------------
                -- DATA BITS
                --------------------------------------------------
                when DATA_BITS =>

                    busy_reg <= '1';

                    -- UART sends LSB first
                    tx_reg <= data_reg(bit_index);

                    if clk_count = CLKS_PER_BIT - 1 then

                        clk_count <= 0;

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

                    tx_reg   <= '1';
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

                    tx_reg   <= '1';
                    busy_reg <= '0';

                    done_reg <= '1';

                    state <= IDLE;

            end case;

        end if;

    end process;

end architecture rtl;