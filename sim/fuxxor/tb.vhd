-- fpga64_sid_iec with a 64 KB RAM model, for the VICE testprogs on CPU writes to $0000/$0001.
-- ROM_FILE: 16 KB for the c64rom port (BASIC, then KERNAL; the bench points the reset vector at the
-- program), RAM_FILE: 64 KB start contents (the program already in place). Reports every RAM write to
-- $0000/$0001 (the first LOG_WRITES), every CPU write to $D7FF (the VICE testprogs' verdict) and, at the
-- end, the bytes the tests leave their results in.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use std.env.all;

entity tb is
	generic (
		ROM_FILE   : string  := "rom.hex";
		RAM_FILE   : string  := "ram.hex";
		RUN_MS     : natural := 300;
		LOG_WRITES : natural := 40;
		LOG_ACCESS : natural := 0      -- the first n RAM accesses, for bring-up
	);
end tb;

architecture sim of tb is
	constant T : time := 31723 ps;              -- 31.5246 MHz, PAL
	type ram_t is array(0 to 65535) of unsigned(7 downto 0);
	type rom_t is array(0 to 16383) of std_logic_vector(7 downto 0);

	impure function load_ram(name : string) return ram_t is
		file f : text; variable l : line; variable w : std_logic_vector(7 downto 0);
		variable m : ram_t := (others => (others => '0')); variable i : natural := 0;
	begin
		file_open(f, name, read_mode);
		while not endfile(f) and i < 65536 loop
			readline(f, l); hread(l, w); m(i) := unsigned(w); i := i + 1;
		end loop;
		return m;
	end function;

	impure function load_rom(name : string) return rom_t is
		file f : text; variable l : line; variable w : std_logic_vector(7 downto 0);
		variable m : rom_t := (others => (others => '0')); variable i : natural := 0;
	begin
		file_open(f, name, read_mode);
		while not endfile(f) and i < 16384 loop
			readline(f, l); hread(l, w); m(i) := w; i := i + 1;
		end loop;
		return m;
	end function;

	signal clk      : std_logic := '0';
	signal reset_n  : std_logic := '0';
	signal ramAddr  : unsigned(15 downto 0);
	signal ramDin   : unsigned(7 downto 0) := (others => '0');
	signal ramDout  : unsigned(7 downto 0);
	signal ramCE, ramWE : std_logic;
	signal rom_addr : std_logic_vector(13 downto 0) := (others => '0');
	signal rom_data : std_logic_vector(7 downto 0) := (others => '0');
	signal rom_wr   : std_logic := '0';
	signal done     : boolean := false;
begin
	clk <= not clk after T / 2 when not done;

	dut: entity work.fpga64_sid_iec
	port map (
		clk32 => clk, reset_n => reset_n, bios => "00",
		ps2_key => (others => '0'), shift_mod => "00",
		ramAddr => ramAddr, ramDin => ramDin, ramDout => ramDout, ramCE => ramCE, ramWE => ramWE,
		io_cycle => open, ext_cycle => open, refresh => open,
		cia_mode => '0', turbo_mode => "00", turbo_speed => "00", vic_variant => "00", ntscMode => '0',
		hsync => open, vsync => open, palette => "000", r => open, g => open, b => open,
		game => '1', exrom => '1', io_rom => '0', io_ext => '0', io_data => x"FF",
		irq_n => '1', nmi_n => '1', nmi_ack => open,
		romL => open, romH => open, UMAXromH => open, IOE => open, IOF => open,
		freeze_key => open, mod_key => open,
		tape_play => open, tape_rew => open, tape_stop => open, tape_ff => open, tape_reset_counter => open,
		dma_cycle => open, dma_din => open,
		joyA => (others => '0'), joyB => (others => '0'),
		pot1 => x"FF", pot2 => x"FF", pot3 => x"FF", pot4 => x"FF",
		audio_l => open, audio_r => open,
		sid_filter => "00", sid_ver => "00", sid_mode => "000", sid_cfg => "0000",
		sid_fc_off_l => (others => '0'), sid_fc_off_r => (others => '0'),
		sid_ld_clk => clk, sid_ld_addr => (others => '0'), sid_ld_data => (others => '0'), sid_ld_wr => '0',
		sid_digifix => '0',
		pb_i => x"FF", pb_o => open, pa2_i => '1', pa2_o => open, pc2_n_o => open, flag2_n_i => '1',
		sp2_i => '1', sp2_o => open, sp1_i => '1', sp1_o => open,
		cnt2_i => '1', cnt2_o => open, cnt1_i => '1', cnt1_o => open,
		iec_data_o => open, iec_data_i => '1', iec_clk_o => open, iec_clk_i => '1', iec_atn_o => open,
		c64rom_addr => rom_addr, c64rom_data => rom_data, c64rom_wr => rom_wr,
		cass_motor => open, cass_write => open, cass_sense => '1', cass_read => '1'
	);

	-- the ROM image through the core's c64rom port, under reset
	boot: process
		variable rom : rom_t := load_rom(ROM_FILE);
	begin
		for i in 0 to 16383 loop
			wait until rising_edge(clk);
			rom_addr <= std_logic_vector(to_unsigned(i, 14));
			rom_data <= rom(i);
			rom_wr   <= '1';
		end loop;
		wait until rising_edge(clk);
		rom_wr <= '0';
		for i in 1 to 1000 loop
			wait until rising_edge(clk);
		end loop;
		reset_n <= '1';
		report "reset released";
		wait for RUN_MS * 1 ms;
		done <= true;
		wait;
	end process;

	ram: process(clk, done)
		variable mem     : ram_t := load_ram(RAM_FILE);
		variable n       : natural := 0;
		variable na      : natural := 0;
		variable we_last : std_logic := '0';
		variable l       : line;
		procedure show(a : natural; len : natural) is
		begin
			write(l, string'("RAM ")); hwrite(l, std_logic_vector(to_unsigned(a, 16))); write(l, string'(":"));
			for i in 0 to len - 1 loop
				write(l, string'(" ")); hwrite(l, std_logic_vector(mem(a + i)));
			end loop;
			writeline(output, l);
		end procedure;
	begin
		if rising_edge(clk) then
			if ramCE = '1' then
				if na < LOG_ACCESS then
					na := na + 1;
					write(l, string'("ACC ")); hwrite(l, std_logic_vector(ramAddr)); write(l, string'(" "));
					write(l, ramWE); write(l, string'(" ")); hwrite(l, std_logic_vector(ramDout));
					write(l, string'(" ")); hwrite(l, std_logic_vector(mem(to_integer(ramAddr))));
					writeline(output, l);
				end if;
				if ramWE = '1' then
					mem(to_integer(ramAddr)) := ramDout;
					if ramAddr(15 downto 1) = 0 and n < LOG_WRITES then
						n := n + 1;
						write(l, string'("WR ")); write(l, now / 1 us); write(l, string'(" us $000"));
						write(l, to_integer(ramAddr(0 downto 0)));
						write(l, string'(" <- ")); hwrite(l, std_logic_vector(ramDout));
						writeline(output, l);
					end if;
				else
					ramDin <= mem(to_integer(ramAddr));
				end if;
			end if;
			-- a CPU write to $D7FF: no RAM select, but the address and the write strobe are out
			if ramWE = '1' and we_last = '0' and ramAddr = x"D7FF" then
				write(l, string'("D7FF ")); write(l, now / 1 us); write(l, string'(" us <- "));
				hwrite(l, std_logic_vector(ramDout));
				writeline(output, l);
			end if;
			we_last := ramWE;
		end if;
		if done'event and done then
			show(16#0000#, 2);
			show(16#07E7#, 1);
			show(16#08DA#, 1);
			show(16#04C8#, 8);
			show(16#04F0#, 8);
			show(16#0518#, 8);
		end if;
	end process;

	finish_it: process
	begin
		wait until done;
		wait for 1 ns;
		finish;
	end process;
end sim;
