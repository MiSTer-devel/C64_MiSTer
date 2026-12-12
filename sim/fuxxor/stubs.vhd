-- Stand-ins for the core's two Verilog parts, so that GHDL can elaborate fpga64_sid_iec on its own.
-- SID: silent, reads $00. The CIAs are in cia_wrap.vhd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sid_top is
	port (
		reset, clk, ce_1m : in std_logic;
		cs            : in  std_logic_vector(1 downto 0);
		we            : in  std_logic;
		addr          : in  unsigned(4 downto 0);
		data_in       : in  unsigned(7 downto 0);
		data_out      : out unsigned(7 downto 0);
		pot_x_l, pot_y_l, pot_x_r, pot_y_r : in std_logic_vector(7 downto 0) := (others => '0');
		audio_l, audio_r : out std_logic_vector(17 downto 0);
		ext_in_l, ext_in_r : in std_logic_vector(17 downto 0);
		fc_offset_l, fc_offset_r : in std_logic_vector(12 downto 0);
		filter_en, mode : in std_logic_vector(1 downto 0);
		cfg           : in  std_logic_vector(3 downto 0);
		ld_clk        : in  std_logic;
		ld_addr       : in  std_logic_vector(11 downto 0);
		ld_data       : in  std_logic_vector(15 downto 0);
		ld_wr         : in  std_logic
	);
end sid_top;

architecture stub of sid_top is
begin
	data_out <= (others => '0');
	audio_l  <= (others => '0');
	audio_r  <= (others => '0');
end stub;


-- the palette: the bench needs no picture
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fpga64_rgbcolor is
	port (
		palette : in  unsigned(2 downto 0);
		index   : in  unsigned(3 downto 0);
		r, g, b : out unsigned(7 downto 0)
	);
end fpga64_rgbcolor;

architecture stub of fpga64_rgbcolor is
begin
	r <= index & index;
	g <= index & index;
	b <= index & index;
end stub;
