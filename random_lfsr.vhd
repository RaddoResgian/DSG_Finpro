library ieee;
use ieee.std_logic_1164.all;
entity random_lfsr is
  port(clk, rst : in std_logic; bits : out std_logic_vector(15 downto 0));
end entity;
architecture rtl of random_lfsr is
  signal q : std_logic_vector(15 downto 0) := x"ACE1";
begin
  bits <= q;
  process(clk)
  begin
    if rising_edge(clk) then
      if rst='1' then q<=x"ACE1";
      else q<=q(14 downto 0) & (q(15) xor q(13) xor q(12) xor q(10));
      end if;
    end if;
  end process;
end architecture;
