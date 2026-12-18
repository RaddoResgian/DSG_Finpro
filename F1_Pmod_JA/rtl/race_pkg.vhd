library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package race_pkg is
  subtype ms_t is natural range 0 to 9999;
  subtype key_t is natural range 0 to 16; -- 16 = multi-key/invalid
  subtype lcd_line_t is std_logic_vector(127 downto 0);
  type mode_t is (PRACTICE, GP, CHOICE);
  type state_t is (MENU, ARM, READY, COUNTDOWN, RANDOM_HOLD, REACT, SAVE_ROUND, RESULT_VIEW);
  type status_t is (NO_RESULT, VALID_TIME, EARLY, WRONG_KEY, NO_RESPONSE);
  type time_array_t is array (0 to 4) of ms_t;
  type status_array_t is array (0 to 4) of status_t;
  function key_at(row_idx, col_idx : natural) return key_t;
  function text_line(s : string) return lcd_line_t;
  function four_digits(n : ms_t) return string;
  function result_line(s : status_t; t : ms_t) return lcd_line_t;
  function rating_line(t : ms_t) return lcd_line_t;
  function char_byte(n : natural; l : lcd_line_t) return std_logic_vector;
end package;

package body race_pkg is
  function key_at(row_idx, col_idx : natural) return key_t is
    type lut_t is array(0 to 15) of key_t;
    constant lut : lut_t := (1,2,3,10, 4,5,6,11, 7,8,9,12, 0,15,14,13);
  begin
    return lut(4*row_idx+col_idx);
  end function;
  function text_line(s : string) return lcd_line_t is
    variable v : lcd_line_t := (others => '0');
  begin
    for i in 0 to 15 loop
      v(127-i*8 downto 120-i*8) := x"20";
    end loop;
    for i in s'range loop
      if i-s'low < 16 then
        v(127-(i-s'low)*8 downto 120-(i-s'low)*8) :=
          std_logic_vector(to_unsigned(character'pos(s(i)),8));
      end if;
    end loop;
    return v;
  end function;
  function four_digits(n : ms_t) return string is
    variable s : string(1 to 4);
    variable v : natural := n;
  begin
    for i in 4 downto 1 loop
      s(i) := character'val(48 + (v mod 10));
      v := v / 10;
    end loop;
    return s;
  end function;
  function result_line(s : status_t; t : ms_t) return lcd_line_t is
  begin
    case s is
      when VALID_TIME => return text_line("RT: " & four_digits(t) & " ms");
      when EARLY => return text_line("FALSE START");
      when WRONG_KEY => return text_line("WRONG KEY");
      when NO_RESPONSE => return text_line("TIMEOUT");
      when others => return text_line("NO RESULT");
    end case;
  end function;
  function rating_line(t : ms_t) return lcd_line_t is
  begin
    if t < 220 then return text_line("EXCELLENT");
    elsif t <= 280 then return text_line("GOOD");
    elsif t <= 350 then return text_line("AVERAGE");
    else return text_line("SLOW");
    end if;
  end function;
  function char_byte(n : natural; l : lcd_line_t) return std_logic_vector is
  begin
    for i in 0 to 15 loop
      if n=i then return l(127-i*8 downto 120-i*8); end if;
    end loop;
    return x"20";
  end function;
end package body;
