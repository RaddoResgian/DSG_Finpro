library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;

entity tb_keypad_scan is end entity;
architecture test of tb_keypad_scan is
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  signal cols, rows : std_logic_vector(3 downto 0);
  signal code : key_t;
  signal evt, down, ready : std_logic;
  signal pressed : integer range -1 to 15 := -1;
  signal multi, done : boolean := false;
  signal events : natural := 0;
  type expected_t is array(0 to 15) of key_t;
  constant expected : expected_t := (1,2,3,10,4,5,6,11,7,8,9,12,0,15,14,13);
begin
  clk<=not clk after 5 ns when not done else '0';
  dut: entity work.keypad_scan generic map(8,2)
    port map(clk,rst,rows,cols,code,evt,down,ready);
  process(cols,pressed,multi)
    variable v : std_logic_vector(3 downto 0);
  begin
    v:="1111";
    if pressed>=0 then
      if cols(pressed mod 4)='0' then v(pressed/4):='0'; end if;
      if multi and cols((pressed+1) mod 4)='0' then v(pressed/4):='0'; end if;
    end if;
    rows<=v;
  end process;
  process(clk)
  begin
    if rising_edge(clk) and evt='1' then events<=events+1; end if;
  end process;
  process
    variable previous : natural;
  begin
    wait for 30 ns; rst<='0'; wait for 400 ns;
    for i in 0 to 15 loop
      previous:=events; pressed<=i;
      wait until evt='1' for 1 us;
      assert evt='1' and code=expected(i) and down='1'
        report "Key decode failed at matrix index " & integer'image(i) severity failure;
      wait for 1 us;
      assert events=previous+1 report "Held key repeated" severity failure;
      pressed<=-1;
      wait until ready='1' for 2 us;
      assert ready='1' and down='0' report "Release lock failed" severity failure;
    end loop;
    pressed<=0; multi<=true;
    wait until evt='1' for 1 us;
    assert evt='1' and code=16 report "Multiple-key detection failed" severity failure;
    report "tb_keypad_scan PASS" severity note;
    done<=true; wait;
  end process;
  process begin
    wait until done for 100 us;
    assert done report "Keypad test timeout" severity failure; wait;
  end process;
end architecture;
