library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;

entity tb_race_game is end entity;
architecture test of tb_race_game is
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  signal code : key_t := 16;
  signal evt, down : std_logic := '0';
  signal ready : std_logic := '1';
  signal bits : std_logic_vector(15 downto 0) := x"0001";
  signal lamps : std_logic_vector(4 downto 0);
  signal cue : std_logic_vector(3 downto 0);
  signal st : state_t; signal mode_reg : mode_t;
  signal rnum : natural range 1 to 5;
  signal last_t, best, avg : ms_t;
  signal last_s : status_t;
  signal page, entries, valid_n : natural range 0 to 5;
  signal times : time_array_t; signal statuses : status_array_t;
  signal done : boolean := false;
begin
  clk<=not clk after 5 ns when not done else '0';
  dut: entity work.race_game generic map(4,2,3,4,6,30)
    port map(clk,rst,code,evt,down,ready,bits,lamps,cue,st,mode_reg,rnum,last_t,last_s,page,times,statuses,entries,valid_n,best,avg);
  process
    procedure cycles(k:positive) is
    begin
      for i in 1 to k loop wait until rising_edge(clk); wait for 1 ns; end loop;
    end procedure;
    procedure press(k:key_t) is
    begin
      code<=k; evt<='1'; down<='1'; ready<='0';
      cycles(1); evt<='0'; down<='0'; ready<='1';
      cycles(2);
    end procedure;
    procedure go_wait is
    begin
      wait until st=REACT for 10 us; wait for 1 ns;
      assert st=REACT and lamps="00000" report "GO missing" severity failure;
    end procedure;
    procedure reply(k:key_t; delay_ms:positive) is
    begin
      cycles(delay_ms*4);
      press(k);
      assert st=RESULT_VIEW report "Result missing" severity failure;
    end procedure;
    type ints is array(1 to 5) of positive;
    constant samples:ints := (9,7,11,5,8);
  begin
    cycles(3); rst<='0'; cycles(2); press(14);
    wait until lamps="00001" for 10 us; assert lamps="00001" severity failure;
    cycles(12); assert lamps="00011" severity failure;
    cycles(12); assert lamps="00111" severity failure;
    cycles(12); assert lamps="01111" severity failure;
    cycles(12); assert lamps="11111" severity failure;
    go_wait; reply(0,6);
    assert last_s=VALID_TIME and last_t=6 and entries=1 severity failure;
    press(14); press(0);
    assert last_s=EARLY and entries=2 and avg=6 severity failure;
    press(13); assert page=1 and times(0)=6 severity failure;
    press(11); assert mode_reg=GP and entries=0 severity failure;
    for i in 1 to 5 loop
      press(14); go_wait; reply(0,samples(i));
      assert rnum=i and entries=i severity failure;
    end loop;
    assert best=5 and avg=8 and valid_n=5 severity failure;
    press(14); go_wait; reply(0,4);
    assert rnum=1 and entries=1 severity failure;
    press(12); press(14); go_wait;
    assert cue="0010" severity failure;
    reply(2,7); assert last_s=VALID_TIME and last_t=7 severity failure;
    press(14); go_wait; reply(1,5); assert last_s=WRONG_KEY severity failure;
    press(14); go_wait; cycles(125);
    assert last_s=NO_RESPONSE and st=RESULT_VIEW and entries=3 severity failure;
    bits<=x"0000";
    for i in 1 to 4 loop
      press(14); go_wait; assert cue="0001" severity failure; reply(1,i);
    end loop;
    assert entries=5 and valid_n=4 and best=1 and avg=2 and statuses(0)=NO_RESPONSE severity failure;
    press(15); assert st=MENU and entries=0 severity failure;
    report "tb_race_game PASS" severity note;
    done<=true; wait;
  end process;
  process begin
    wait until done for 100 us;
    assert done report "Game test timeout" severity failure; wait;
  end process;
end architecture;
