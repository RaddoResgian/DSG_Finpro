library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity tb_pmod_clp is end entity;
architecture test of tb_pmod_clp is
  signal clk : std_logic := '0';
  signal rst : std_logic := '1';
  signal a : lcd_line_t := text_line("RT: 0243 ms");
  signal b : lcd_line_t := text_line("GOOD");
  signal data : std_logic_vector(7 downto 0);
  signal rs,rw,e : std_logic;
  signal done : boolean := false;
begin
  clk<=not clk after 5 ns when not done else '0';
  dut: entity work.pmod_clp generic map(1,20)
    port map(clk,rst,a,b,data,rs,rw,e);
  process
    procedure check_byte(d:std_logic_vector(7 downto 0); r:std_logic) is
    begin
      wait until falling_edge(e) for 1 ms;
      assert e='0' and data=d and rs=r and rw='0'
        report "LCD bus byte mismatch" severity failure;
    end procedure;
  begin
    wait for 30 ns; rst<='0';
    check_byte(x"30",'0'); check_byte(x"30",'0'); check_byte(x"30",'0');
    check_byte(x"38",'0'); check_byte(x"08",'0'); check_byte(x"01",'0');
    check_byte(x"06",'0'); check_byte(x"0C",'0'); check_byte(x"80",'0');
    for i in 0 to 15 loop check_byte(char_byte(i,a),'1'); end loop;
    check_byte(x"C0",'0');
    for i in 0 to 15 loop check_byte(char_byte(i,b),'1'); end loop;
    a<=text_line("BEST 0200 ms"); b<=text_line("AVG 0240 ms 5/5");
    check_byte(x"80",'0');
    for i in 0 to 15 loop check_byte(char_byte(i,a),'1'); end loop;
    check_byte(x"C0",'0');
    for i in 0 to 15 loop check_byte(char_byte(i,b),'1'); end loop;
    report "tb_pmod_clp PASS" severity note; done<=true; wait;
  end process;
  process begin
    wait until done for 2 ms;
    assert done report "LCD test timeout" severity failure; wait;
  end process;
end architecture;
