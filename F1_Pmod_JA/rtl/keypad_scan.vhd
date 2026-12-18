library ieee;
use ieee.std_logic_1164.all;
use work.race_pkg.all;

-- One column is pulled low; inactive columns are high impedance.
-- Column/row index zero is the leftmost/topmost key position.
entity keypad_scan is
  generic(SLOT_CYCLES : positive := 12500; RELEASE_FRAMES : positive := 25);
  port(clk, rst : in std_logic;
       rows : in std_logic_vector(3 downto 0);
       col_drive : out std_logic_vector(3 downto 0);
       key_code : out key_t;
       key_event, key_down, release_ready : out std_logic);
end entity;
architecture rtl of keypad_scan is
  signal meta, sync : std_logic_vector(3 downto 0) := "1111";
  attribute ASYNC_REG : string;
  attribute ASYNC_REG of meta, sync : signal is "TRUE";
  signal col : natural range 0 to 3 := 0;
  signal tick : natural range 0 to SLOT_CYCLES-1 := 0;
  signal found : natural range 0 to 16 := 0;
  signal first_key : key_t := 16;
  signal blocked : std_logic := '0';
  signal release_count : natural range 0 to RELEASE_FRAMES-1 := 0;
begin
  release_ready <= not blocked;
  process(col, rst)
    variable v : std_logic_vector(3 downto 0);
  begin
    v := (others => 'Z');
    if rst='0' then v(col) := '0'; end if;
    col_drive <= v;
  end process;
  process(clk)
    variable n : natural range 0 to 16;
    variable k : key_t;
  begin
    if rising_edge(clk) then
      meta <= rows; sync <= meta; key_event <= '0';
      if rst='1' then
        col<=0; tick<=0; found<=0; first_key<=16;
        blocked<='0'; release_count<=0; key_code<=16; key_down<='0';
      elsif tick=SLOT_CYCLES-1 then
        tick<=0; n:=found; k:=first_key;
        for r in 0 to 3 loop
          if sync(r)='0' then
            if n=0 then k:=key_at(r,col); end if;
            n:=n+1;
          end if;
        end loop;
        if col=3 then
          col<=0; found<=0; first_key<=16;
          if n=0 then
            key_down<='0';
            if blocked='1' then
              if release_count=RELEASE_FRAMES-1 then
                blocked<='0'; release_count<=0;
              else release_count<=release_count+1; end if;
            end if;
          else
            key_down<='1'; release_count<=0;
            if n=1 then key_code<=k; else key_code<=16; end if;
            if blocked='0' then key_event<='1'; blocked<='1'; end if;
          end if;
        else
          col<=col+1; found<=n; first_key<=k;
        end if;
      else tick<=tick+1; end if;
    end if;
  end process;
end architecture;
