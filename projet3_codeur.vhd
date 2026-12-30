-- Codeur incremental : filtre, comptage x4, detection de faute, et vitesse.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity codeur is
  generic (FENETRE : positive := 500_000);                  -- 10 ms a 50 MHz
  port (clk, rst, a, b : in std_logic;
        position : out signed(31 downto 0);
        vitesse  : out signed(15 downto 0);                 -- pas par fenetre
        faute    : out std_logic);                          -- A et B ont change ensemble
end entity;

architecture rtl of codeur is
  type file3 is array (1 downto 0) of std_logic_vector(3 downto 0);
  signal h      : file3 := (others => "0000");
  signal ab, av : std_logic_vector(1 downto 0) := "00";
  signal pos    : signed(31 downto 0) := (others => '0');
  signal accu   : signed(15 downto 0) := (others => '0');
  signal t      : natural range 0 to FENETRE - 1 := 0;
begin
  position <= pos;
  process (clk)
    variable d : integer range -1 to 1;
  begin
    if rising_edge(clk) then
      h(1) <= h(1)(2 downto 0) & a;                         -- synchroniser et filtrer
      h(0) <= h(0)(2 downto 0) & b;
      for i in 0 to 1 loop                                  -- il faut 3 lectures identiques
        if    h(i)(3 downto 1) = "111" then ab(i) <= '1';
        elsif h(i)(3 downto 1) = "000" then ab(i) <= '0';
        end if;
      end loop;

      av <= ab; d := 0; faute <= '0';
      case std_logic_vector'(av & ab) is
        when "0010" | "1011" | "1101" | "0100" => d := 1;   -- 00 10 11 01 00 : sens positif
        when "0001" | "0111" | "1110" | "1000" => d := -1;
        when "0011" | "1100" | "0110" | "1001" => faute <= '1';
        when others => null;
      end case;
      pos <= pos + d;

      if t = FENETRE - 1 then t <= 0; vitesse <= accu + d; accu <= (others => '0');
      else t <= t + 1; accu <= accu + d;
      end if;
      if rst = '1' then pos <= (others => '0'); accu <= (others => '0'); t <= 0; end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini, a, b, parasite, faute : std_logic := '0';
  signal rst : std_logic := '1';
  signal p : signed(31 downto 0);
  signal v : signed(15 downto 0);
  signal fautes : natural := 0;
  signal a_fil  : std_logic;
begin
  clk   <= not clk after 10 ns when fini = '0' else '0';
  a_fil <= a xor parasite;
  circuit : entity work.codeur generic map (50_000) port map (clk, rst, a_fil, b, p, v, faute);  -- fenetre de 1 ms
  fautes <= fautes + 1 when rising_edge(clk) and faute = '1';

  bruit : process                                           -- des pics de 30 ns, sans arret
  begin
    while fini = '0' loop wait for 1370 ns; parasite <= '1'; wait for 30 ns; parasite <= '0'; end loop;
    wait;
  end process;

  process
    variable phase : natural := 0;
    procedure tourner(pas : natural; sens : integer; duree : time) is
    begin
      for k in 1 to pas loop
        phase := (phase + 4 + sens) mod 4;
        case phase is
          when 0 => a <= '0'; b <= '0';  when 1 => a <= '1'; b <= '0';
          when 2 => a <= '1'; b <= '1';  when others => a <= '0'; b <= '1';
        end case;
        wait for duree;
      end loop;
    end procedure;
    procedure voir(t : string) is
    begin report t & " : position " & integer'image(to_integer(p)) & ", vitesse " & integer'image(to_integer(v)) & " pas/ms, fautes " & integer'image(fautes); end procedure;
  begin
    wait for 100 ns; rst <= '0';
    tourner(4000, 1, 5 us);   voir("4000 pas en avant, 200 pas/ms ");
    tourner(1500, -1, 10 us); voir("1500 pas en arriere, 100 pas/ms");
    wait for 2 ms;            voir("arret                         ");
    tourner(2000, 1, 40 ns);  wait for 1 us; voir("2000 pas, beaucoup trop vite  ");
    fini <= '1'; wait;
  end process;
end architecture;
