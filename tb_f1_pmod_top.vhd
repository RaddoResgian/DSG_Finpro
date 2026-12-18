library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity tb_f1_pmod_top is end entity;
architecture test of tb_f1_pmod_top is
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  signal cols,rows,led : std_logic_vector(3 downto 0);
  signal rgb_r,rgb_g,rgb_b,rs,rw,e : std_logic;
  signal data : std_logic_vector(7 downto 0);
  signal pressed : integer range -1 to 15 := -1;
  signal done : boolean := false;
begin
  clk<=not clk after 4 ns when not done else '0';
  -- Accelerated timers: 64 clock cycles per virtual millisecond.
  dut: entity work.f1_pmod_top generic map(64,1,8,2,3,5,4,7,60,20)
    port map(clk,rst,rows,cols,led,rgb_r,rgb_g,rgb_b,data,rs,rw,e);
  process(cols,pressed)
    variable v : std_logic_vector(3 downto 0);
  begin
    v:="1111";
    if pressed>=0 then
      if cols(pressed mod 4)='0' then v(pressed/4):='0'; end if;
    end if;
    rows<=v;
  end process;
  process
  begin
    wait for 100 ns; rst<='0'; wait for 500 ns;
    pressed<=14; -- matrix index 14 = E
    wait for 500 ns; pressed<=-1;
    wait until led="1111" and rgb_r='1' for 50 us;
    assert led="1111" and rgb_r='1' report "All five lights did not illuminate" severity failure;
    wait until led="0000" and rgb_r='0' for 20 us;
    assert led="0000" and rgb_r='0' report "Lights did not extinguish" severity failure;
    wait for 2 us; pressed<=12; -- matrix index 12 = key 0
    wait for 500 ns; pressed<=-1;
    wait for 2 us;
    assert led="0000" and rgb_r='0' and rw='0' severity failure;
    report "tb_f1_pmod_top PASS (integration smoke test)" severity note;
    done<=true; wait;
  end process;
  process begin
    wait until done for 100 us;
    assert done report "Top-level test timeout" severity failure; wait;
  end process;
end architecture;
