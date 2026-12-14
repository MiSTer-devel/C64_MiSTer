-- mos6526 (rtl/mos6526.v, Verilog) for GHDL: MiSTer's former VHDL CIA (cia6526_old.vhd, FPGA64 by Peter
-- Wendrich, in rtl/ until b304132, 2019) behind the current interface. Register writes and reads are
-- strobed in the CPU cycle (phi2_n, CYCLE_CPUC), the timers count on phi2_p (CYCLE_CPUF), as the old core
-- did with pulseWrIo/pulseRd and enableCia. Serial port and CNT are not modelled.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mos6526 is
	port (
		clk           : in  std_logic;
		mode          : in  std_logic := '0';
		phi2_p, phi2_n, res_n, cs_n, rw : in std_logic;
		rs            : in  unsigned(3 downto 0);
		db_in         : in  unsigned(7 downto 0);
		db_out        : out unsigned(7 downto 0);
		pa_in         : in  unsigned(7 downto 0);
		pa_out, pa_oe : out unsigned(7 downto 0);
		pb_in         : in  unsigned(7 downto 0);
		pb_out, pb_oe : out unsigned(7 downto 0);
		flag_n        : in  std_logic;
		pc_n          : out std_logic;
		tod, sp_in    : in  std_logic;
		sp_out        : out std_logic;
		cnt_in        : in  std_logic;
		cnt_out       : out std_logic;
		irq_n         : out std_logic
	);
end mos6526;

architecture wrap of mos6526 is
	signal reset, we, rd : std_logic;
begin
	reset <= not res_n;
	we    <= phi2_n and not cs_n and not rw;
	rd    <= phi2_n and not cs_n and rw;

	cia: entity work.cia6526
	port map (
		clk => clk, todClk => tod, reset => reset, enable => phi2_p,
		cs => not cs_n, we => we, rd => rd,
		addr => rs, di => db_in, do => db_out,
		ppai => pa_in, ppao => pa_out, ppad => pa_oe,
		ppbi => pb_in, ppbo => pb_out, ppbd => pb_oe,
		flag_n => flag_n, irq_n => irq_n
	);

	pc_n    <= '1';
	sp_out  <= '1';
	cnt_out <= '1';
end wrap;
