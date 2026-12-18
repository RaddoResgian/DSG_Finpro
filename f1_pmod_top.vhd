library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity f1_pmod_top is
  generic(CYCLES_PER_MS : positive := 125000; CYCLES_PER_US : positive := 125;
          SLOT_CYCLES : positive := 12500; RELEASE_FRAMES : positive := 25;
          READY_MS : positive := 500; LIGHT_MS : positive := 1000;
          MIN_WAIT_MS : positive := 1500; MAX_WAIT_MS : positive := 4000;
          LIMIT_MS : positive := 5000; LCD_POWER_US : positive := 50000);
  port(sysclk : in std_logic; reset_sw : in std_logic;
       kp_rows : in std_logic_vector(3 downto 0);
       kp_cols : out std_logic_vector(3 downto 0);
       led : out std_logic_vector(3 downto 0);
       rgb_r, rgb_g, rgb_b : out std_logic;
       lcd_data : out std_logic_vector(7 downto 0);
       lcd_rs, lcd_rw, lcd_e : out std_logic);
end entity;
architecture rtl of f1_pmod_top is
  signal reset_meta, rst : std_logic := '1';
  attribute ASYNC_REG : string;
  attribute ASYNC_REG of reset_meta, rst : signal is "TRUE";
  signal code : key_t;
  signal event_key, down_key, release_ok : std_logic;
  signal bits : std_logic_vector(15 downto 0);
  signal lights : std_logic_vector(4 downto 0);
  signal cue : std_logic_vector(3 downto 0);
  signal st : state_t; signal mode_reg : mode_t;
  signal rnum : natural range 1 to 5;
  signal last_t, best, avg : ms_t;
  signal last_s : status_t;
  signal page, entries, valid_n : natural range 0 to 5;
  signal times : time_array_t; signal statuses : status_array_t;
  signal a,b : lcd_line_t;
begin
  process(sysclk)
  begin
    if rising_edge(sysclk) then reset_meta<=reset_sw; rst<=reset_meta; end if;
  end process;
  keypad_i: entity work.keypad_scan generic map(SLOT_CYCLES, RELEASE_FRAMES)
    port map(sysclk,rst,kp_rows,kp_cols,code,event_key,down_key,release_ok);
  random_i: entity work.random_lfsr port map(sysclk,rst,bits);
  game_i: entity work.race_game generic map(CYCLES_PER_MS,READY_MS,LIGHT_MS,MIN_WAIT_MS,MAX_WAIT_MS,LIMIT_MS)
    port map(sysclk,rst,code,event_key,down_key,release_ok,bits,lights,cue,st,mode_reg,rnum,last_t,last_s,page,times,statuses,entries,valid_n,best,avg);
  text_i: entity work.display_text
    port map(st,mode_reg,rnum,last_t,last_s,page,entries,valid_n,times,statuses,best,avg,a,b);
  lcd_i: entity work.pmod_clp generic map(CYCLES_PER_US,LCD_POWER_US)
    port map(sysclk,rst,a,b,lcd_data,lcd_rs,lcd_rw,lcd_e);
  led<=lights(3 downto 0) or cue;
  rgb_r<=lights(4);
  rgb_g<='0'; rgb_b<='0';
end architecture;
