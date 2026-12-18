library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity display_text is
  port(st : in state_t; mode_sel : in mode_t;
       round_no : in natural range 1 to 5;
       last_time : in ms_t; last_status : in status_t;
       page, entries, valid_entries : in natural range 0 to 5;
       times : in time_array_t; statuses : in status_array_t;
       best_time, avg_time : in ms_t;
       line_a, line_b : out lcd_line_t);
end entity;
architecture rtl of display_text is
begin
  process(st,mode_sel,round_no,last_time,last_status,page,entries,valid_entries,times,statuses,best_time,avg_time)
    variable r : character;
  begin
    r:=character'val(48+round_no);
    line_a<=text_line("F1 REACTION");
    line_b<=text_line("E: START");
    case st is
      when MENU =>
        case mode_sel is
          when PRACTICE => line_a<=text_line("A PRACTICE");
          when GP => line_a<=text_line("B GRAND PRIX");
          when CHOICE => line_a<=text_line("C CHOICE TEST");
        end case;
        line_b<=text_line("A/B/C MODE E:GO");
      when ARM =>
        line_a<=text_line("ROUND " & r);
        line_b<=text_line("RELEASE KEYPAD");
      when READY | COUNTDOWN | RANDOM_HOLD =>
        line_a<=text_line("ROUND " & r);
        line_b<=text_line("WAIT FOR LIGHTS");
      when REACT =>
        line_a<=text_line("GO!");
        if mode_sel=CHOICE then line_b<=text_line("MATCH LED 1-4");
        else line_b<=text_line("PRESS 0"); end if;
      when SAVE_ROUND | RESULT_VIEW =>
        if page>0 and page<=entries then
          line_a<=text_line("HISTORY " & character'val(48+page) & "/" & character'val(48+entries));
          line_b<=result_line(statuses(page-1),times(page-1));
        elsif mode_sel=GP and round_no=5 and st=RESULT_VIEW then
          if valid_entries=0 then
            line_a<=text_line("NO VALID ROUNDS");
            line_b<=text_line("D: HISTORY");
          else
            line_a<=text_line("BEST " & four_digits(best_time) & " ms");
            line_b<=text_line("AVG " & four_digits(avg_time) & " ms " & character'val(48+valid_entries) & "/5");
          end if;
        else
          line_a<=result_line(last_status,last_time);
          if last_status=VALID_TIME then line_b<=rating_line(last_time);
          else line_b<=text_line("E:NEXT D:HISTORY"); end if;
        end if;
    end case;
  end process;
end architecture;
