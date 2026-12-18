library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity tb_display_text is end entity;
architecture test of tb_display_text is
  signal st : state_t := MENU;
  signal mode_reg : mode_t := PRACTICE;
  signal rnum : natural range 1 to 5 := 1;
  signal last_t,best,avg : ms_t := 0;
  signal last_s : status_t := NO_RESULT;
  signal page,entries,valid_n : natural range 0 to 5 := 0;
  signal times : time_array_t := (others=>0);
  signal statuses : status_array_t := (others=>NO_RESULT);
  signal a,b : lcd_line_t;
begin
  dut: entity work.display_text port map(st,mode_reg,rnum,last_t,last_s,page,entries,valid_n,times,statuses,best,avg,a,b);
  process
  begin
    wait for 10 ns; assert a=text_line("A PRACTICE") severity failure;
    st<=RESULT_VIEW; last_t<=243; last_s<=VALID_TIME;
    wait for 10 ns; assert a=text_line("RT: 0243 ms") and b=text_line("GOOD") severity failure;
    last_s<=EARLY; wait for 10 ns; assert a=text_line("FALSE START") severity failure;
    mode_reg<=GP; rnum<=5; entries<=5; valid_n<=4; best<=200; avg<=240;
    wait for 10 ns; assert a=text_line("BEST 0200 ms") and b=text_line("AVG 0240 ms 4/5") severity failure;
    page<=1; times(0)<=243; statuses(0)<=VALID_TIME;
    wait for 10 ns; assert a=text_line("HISTORY 1/5") and b=text_line("RT: 0243 ms") severity failure;
    report "tb_display_text PASS" severity note; wait;
  end process;
end architecture;
