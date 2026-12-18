library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity reaction_timer is
  generic(CYCLES_PER_MS : positive := 125000);
  port(clk, rst, active : in std_logic; elapsed : out ms_t; ms_edge : out std_logic);
end entity;
architecture rtl of reaction_timer is
  signal div : natural range 0 to CYCLES_PER_MS-1 := 0;
  signal count_ms : ms_t := 0;
begin
  elapsed<=count_ms;
  ms_edge<='1' when active='1' and div=CYCLES_PER_MS-1 else '0';
  process(clk)
  begin
    if rising_edge(clk) then
      if rst='1' or active='0' then div<=0; count_ms<=0;
      elsif div=CYCLES_PER_MS-1 then
        div<=0;
        if count_ms<9999 then count_ms<=count_ms+1; end if;
      else div<=div+1; end if;
    end if;
  end process;
end architecture;
