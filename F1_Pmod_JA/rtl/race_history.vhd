library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;
entity race_history is
  port(clk, rst, clear_mem, push_result : in std_logic;
       latest_time : in ms_t; latest_status : in status_t;
       times : out time_array_t; statuses : out status_array_t;
       entries, valid_entries : out natural range 0 to 5;
       best_time, avg_time : out ms_t);
end entity;
architecture rtl of race_history is
  signal t : time_array_t := (others=>0);
  signal s : status_array_t := (others=>NO_RESULT);
  signal count : natural range 0 to 5 := 0;
begin
  times<=t; statuses<=s; entries<=count;
  process(clk)
  begin
    if rising_edge(clk) then
      if rst='1' or clear_mem='1' then
        t<=(others=>0); s<=(others=>NO_RESULT); count<=0;
      elsif push_result='1' then
        if count<5 then
          t(count)<=latest_time; s(count)<=latest_status; count<=count+1;
        else
          for i in 0 to 3 loop t(i)<=t(i+1); s(i)<=s(i+1); end loop;
          t(4)<=latest_time; s(4)<=latest_status;
        end if;
      end if;
    end if;
  end process;
  process(t,s)
    variable sum : natural range 0 to 49995;
    variable best : ms_t;
    variable valid_n : natural range 0 to 5;
  begin
    sum:=0; best:=9999; valid_n:=0;
    for i in 0 to 4 loop
      if s(i)=VALID_TIME then
        sum:=sum+t(i); valid_n:=valid_n+1;
        if t(i)<best then best:=t(i); end if;
      end if;
    end loop;
    valid_entries<=valid_n;
    if valid_n=0 then best_time<=0; avg_time<=0;
    else
      best_time<=best;
      case valid_n is
        when 1 => avg_time<=sum;
        when 2 => avg_time<=sum/2;
        when 3 => avg_time<=sum/3;
        when 4 => avg_time<=sum/4;
        when others => avg_time<=sum/5;
      end case;
    end if;
  end process;
end architecture;
