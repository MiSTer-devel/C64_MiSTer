-- rtl/dprom.vhd for simulation: the contents come from INIT_FILE read as text, one hex word per line
-- (the bench writes such files under the .mif names); a file that does not open leaves the ROM at zero.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity dprom is
	generic (
		INIT_FILE  : string  := "";
		ADDR_WIDTH : natural := 14;
		DATA_WIDTH : natural := 8
	);
	port (
		wrclock   : in  std_logic;
		wraddress : in  std_logic_vector((ADDR_WIDTH - 1) downto 0) := (others => '0');
		data      : in  std_logic_vector((DATA_WIDTH - 1) downto 0) := (others => '0');
		wren      : in  std_logic := '0';
		rdclock   : in  std_logic;
		rdaddress : in  std_logic_vector((ADDR_WIDTH - 1) downto 0);
		q         : out std_logic_vector((DATA_WIDTH - 1) downto 0);
		cs        : in  std_logic := '1'
	);
end dprom;

architecture sim of dprom is
	subtype word_t is std_logic_vector((DATA_WIDTH-1) downto 0);
	type memory_t is array(0 to 2**ADDR_WIDTH-1) of word_t;

	impure function load(name : string) return memory_t is
		file f       : text;
		variable st  : file_open_status;
		variable l   : line;
		variable w   : word_t;
		variable m   : memory_t := (others => (others => '0'));
		variable i   : natural := 0;
	begin
		if name = "" then
			return m;
		end if;
		file_open(st, f, name, read_mode);
		if st /= open_ok then
			return m;
		end if;
		while not endfile(f) and i < 2**ADDR_WIDTH loop
			readline(f, l);
			hread(l, w);
			m(i) := w;
			i := i + 1;
		end loop;
		file_close(f);
		report "dprom: " & name & " " & integer'image(i) & " words";
		return m;
	end function;

	shared variable ram : memory_t := load(INIT_FILE);
	signal q0 : word_t;
begin
	q <= q0 when cs = '1' else (others => '1');

	process(wrclock) begin
		if rising_edge(wrclock) then
			if wren = '1' then
				ram(to_integer(unsigned(wraddress))) := data;
			end if;
		end if;
	end process;

	process(rdclock) begin
		if rising_edge(rdclock) then
			q0 <= ram(to_integer(unsigned(rdaddress)));
		end if;
	end process;
end sim;
