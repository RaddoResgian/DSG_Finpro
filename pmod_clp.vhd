library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;

-- PmodCLP 8-bit write-only KS0066-compatible driver.
-- At hardware clock, each enable phase is one microsecond.
entity pmod_clp is
  generic(CYCLES_PER_US : positive := 125; POWER_US : positive := 50000);
  port(clk, rst : in std_logic; line_a, line_b : in lcd_line_t;
       lcd_data : out std_logic_vector(7 downto 0);
       lcd_rs, lcd_rw, lcd_e : out std_logic);
end entity;
architecture rtl of pmod_clp is
  type bus_state_t is (POWERUP, PREP_BYTE, E_RISE, E_FALL, HOLD_DATA, WAIT_CMD, NEXT_FRAME);
  signal st : bus_state_t := POWERUP;
  signal pre : natural range 0 to CYCLES_PER_US-1 := 0;
  signal delay_us : natural range 0 to POWER_US+5000 := POWER_US;
  signal idx : natural range 0 to 41 := 0;
  signal snap_a, snap_b : lcd_line_t := (others=>'0');
begin
  lcd_rw<='0';
  process(clk)
  begin
    if rising_edge(clk) then
      if rst='1' then
        st<=POWERUP; pre<=0; delay_us<=POWER_US; idx<=0;
        lcd_rs<='0'; lcd_e<='0'; lcd_data<=(others=>'0');
        snap_a<=(others=>'0'); snap_b<=(others=>'0');
      elsif pre=CYCLES_PER_US-1 then
        pre<=0;
        case st is
          when POWERUP | NEXT_FRAME =>
            if delay_us>1 then delay_us<=delay_us-1;
            else snap_a<=line_a; snap_b<=line_b; st<=PREP_BYTE; end if;
          when PREP_BYTE =>
            lcd_e<='0'; lcd_rs<='0';
            case idx is
              when 0 | 1 | 2 => lcd_data<=x"30";
              when 3 => lcd_data<=x"38"; -- 8 bits, 2 lines
              when 4 => lcd_data<=x"08"; -- display off
              when 5 => lcd_data<=x"01"; -- clear
              when 6 => lcd_data<=x"06"; -- increment address
              when 7 => lcd_data<=x"0C"; -- display on
              when 8 => lcd_data<=x"80"; -- first line
              when 9 to 24 => lcd_data<=char_byte(idx-9,snap_a); lcd_rs<='1';
              when 25 => lcd_data<=x"C0"; -- second line
              when 26 to 41 => lcd_data<=char_byte(idx-26,snap_b); lcd_rs<='1';
            end case;
            st<=E_RISE;
          when E_RISE => lcd_e<='1'; st<=E_FALL;
          when E_FALL => lcd_e<='0'; st<=HOLD_DATA;
          when HOLD_DATA =>
            if idx=0 then delay_us<=5000;
            elsif idx=1 or idx=2 then delay_us<=200;
            elsif idx=5 then delay_us<=3000;
            else delay_us<=60; end if;
            st<=WAIT_CMD;
          when WAIT_CMD =>
            if delay_us>1 then delay_us<=delay_us-1;
            elsif idx=41 then idx<=8; delay_us<=5000; st<=NEXT_FRAME;
            else idx<=idx+1; st<=PREP_BYTE; end if;
        end case;
      else pre<=pre+1; end if;
    end if;
  end process;
end architecture;
