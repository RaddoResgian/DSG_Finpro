library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.race_pkg.all;

entity race_game is
  generic(CYCLES_PER_MS : positive := 125000;
          READY_MS : positive := 500; LIGHT_MS : positive := 1000;
          MIN_WAIT_MS : positive := 1500; MAX_WAIT_MS : positive := 4000;
          LIMIT_MS : positive := 5000);
  port(clk, rst : in std_logic;
       key_code : in key_t; key_event, key_down, release_ready : in std_logic;
       random_bits : in std_logic_vector(15 downto 0);
       lamps : out std_logic_vector(4 downto 0);
       cue : out std_logic_vector(3 downto 0);
       current_state : out state_t; current_mode : out mode_t;
       round_no : out natural range 1 to 5;
       last_time : out ms_t; last_status : out status_t;
       page : out natural range 0 to 5;
       times : out time_array_t; statuses : out status_array_t;
       entries, valid_entries : out natural range 0 to 5;
       best_time, avg_time : out ms_t);
end entity;

architecture rtl of race_game is
  signal st : state_t := MENU;
  signal mode_reg : mode_t := PRACTICE;
  signal rnum : natural range 1 to 5 := 1;
  signal lamp_n : natural range 1 to 5 := 1;
  signal div : natural range 0 to CYCLES_PER_MS-1 := 0;
  signal stage_ms : natural range 0 to 9999 := 0;
  signal hold_ms : natural range MIN_WAIT_MS to MAX_WAIT_MS := MIN_WAIT_MS;
  signal target_key : natural range 1 to 4 := 1;
  signal last_t : ms_t := 0;
  signal last_s : status_t := NO_RESULT;
  signal page_reg : natural range 0 to 5 := 0;
  signal clear_mem, push_strobe, timer_enable, timer_edge : std_logic := '0';
  signal elapsed : ms_t;
  signal n : natural range 0 to 5;
begin
  assert MIN_WAIT_MS<=MAX_WAIT_MS and MAX_WAIT_MS<=9999 and
    READY_MS<=9999 and LIGHT_MS<=9999 and LIMIT_MS<=9999
    report "Unsupported timing generic" severity failure;
  current_state<=st; current_mode<=mode_reg; round_no<=rnum;
  last_time<=last_t; last_status<=last_s; page<=page_reg; entries<=n;
  push_strobe<='1' when st=SAVE_ROUND else '0';
  timer_enable<='1' when st=REACT else '0';
  timer_i: entity work.reaction_timer generic map(CYCLES_PER_MS)
    port map(clk,rst,timer_enable,elapsed,timer_edge);
  history_i: entity work.race_history
    port map(clk,rst,clear_mem,push_strobe,last_t,last_s,times,statuses,n,valid_entries,best_time,avg_time);

  process(st,lamp_n,mode_reg,target_key)
    variable l : std_logic_vector(4 downto 0);
    variable c : std_logic_vector(3 downto 0);
  begin
    l:=(others=>'0'); c:=(others=>'0');
    if st=COUNTDOWN or st=RANDOM_HOLD then
      for i in 0 to 4 loop
        if i<lamp_n then l(i):='1'; end if;
      end loop;
    elsif st=REACT and mode_reg=CHOICE then
      c(target_key-1):='1';
    end if;
    lamps<=l; cue<=c;
  end process;

  process(clk)
    variable tick_ms : boolean;
  begin
    if rising_edge(clk) then
      clear_mem<='0';
      tick_ms := div=CYCLES_PER_MS-1;
      if rst='1' then
        st<=MENU; mode_reg<=PRACTICE; rnum<=1; lamp_n<=1;
        div<=0; stage_ms<=0; hold_ms<=MIN_WAIT_MS; target_key<=1;
        last_t<=0; last_s<=NO_RESULT; page_reg<=0;
      else
        if st=READY or st=COUNTDOWN or st=RANDOM_HOLD then
          if tick_ms then div<=0; else div<=div+1; end if;
        else div<=0; end if;

        case st is
          when MENU | RESULT_VIEW =>
            if key_event='1' then
              case key_code is
                when 10 | 11 | 12 => -- A/B/C: select mode, clear session
                  if key_code=10 then mode_reg<=PRACTICE;
                  elsif key_code=11 then mode_reg<=GP;
                  else mode_reg<=CHOICE; end if;
                  st<=MENU; rnum<=1; page_reg<=0; clear_mem<='1';
                  last_t<=0; last_s<=NO_RESULT;
                when 14 => -- E: start/next
                  if st=MENU or (mode_reg=GP and rnum=5) then
                    rnum<=1; clear_mem<='1';
                  elsif rnum=5 then rnum<=1;
                  else rnum<=rnum+1; end if;
                  st<=ARM; lamp_n<=1; stage_ms<=0; div<=0;
                  page_reg<=0; last_t<=0; last_s<=NO_RESULT;
                when 13 => -- D: cycle history
                  if st=RESULT_VIEW then
                    if page_reg>=n then page_reg<=0; else page_reg<=page_reg+1; end if;
                  end if;
                when 15 => -- F: fresh menu (retains selected mode)
                  st<=MENU; rnum<=1; page_reg<=0; clear_mem<='1';
                  last_t<=0; last_s<=NO_RESULT;
                when others => null;
              end case;
            end if;
          when ARM =>
            -- Wait for E to be released; holding start is not a false start.
            if release_ready='1' and key_down='0' then st<=READY;stage_ms<=0; div<=0; end if;
          when READY | COUNTDOWN | RANDOM_HOLD =>
            if key_down='1' then
              last_t<=0; last_s<=EARLY; st<=SAVE_ROUND;
            elsif tick_ms then
              case st is
                when READY =>
                  if stage_ms=READY_MS-1 then
                    st<=COUNTDOWN; lamp_n<=1; stage_ms<=0;
                  else stage_ms<=stage_ms+1; end if;
                when COUNTDOWN =>
                  if stage_ms=LIGHT_MS-1 then
                    stage_ms<=0; lamp_n<=lamp_n+1;
                    if lamp_n=4 then
                      st<=RANDOM_HOLD;
                      hold_ms<=MIN_WAIT_MS + (to_integer(unsigned(random_bits)) mod (MAX_WAIT_MS-MIN_WAIT_MS+1));
                    end if;
                  else stage_ms<=stage_ms+1; end if;
                when RANDOM_HOLD =>
                  if stage_ms=hold_ms-1 then
                    target_key<=1+to_integer(unsigned(random_bits(1 downto 0)));
                    st<=REACT; stage_ms<=0;
                  else stage_ms<=stage_ms+1; end if;
                when others => null;
              end case;
            end if;
          when REACT =>
            if elapsed>=LIMIT_MS or (timer_edge='1' and elapsed=LIMIT_MS-1) then
              last_t<=0; last_s<=NO_RESPONSE; st<=SAVE_ROUND;
            elsif key_down='1' then
              if timer_edge='1' and elapsed<9999 then last_t<=elapsed+1;
              else last_t<=elapsed; end if;
              if (mode_reg=CHOICE and key_code=target_key) or
                 (mode_reg/=CHOICE and key_code=0) then
                last_s<=VALID_TIME;
              else last_s<=WRONG_KEY; end if;
              st<=SAVE_ROUND;
            end if;
          when SAVE_ROUND => st<=RESULT_VIEW;
        end case;
      end if;
    end if;
  end process;
end architecture;
