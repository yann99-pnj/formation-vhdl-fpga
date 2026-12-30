-- Un compteur modulo N generique, et une cascade : dixiemes, secondes.
library ieee;
use ieee.std_logic_1164.all;

entity compteur is
  generic (N : positive := 10);
  port (clk, rst, en : in  std_logic;
        valeur       : out natural range 0 to N - 1;
        retenue      : out std_logic);          -- vaut 1 pendant UN coup d'horloge
end entity;

architecture rtl of compteur is
  signal c : natural range 0 to N - 1 := 0;
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then c <= 0;
      elsif en = '1' then
        if c = N - 1 then c <= 0; else c <= c + 1; end if;
      end if;
    end if;
  end process;
  valeur  <= c;
  retenue <= '1' when en = '1' and c = N - 1 else '0';
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity chrono is
  generic (F_HORLOGE : positive := 50_000_000);           -- 50 MHz sur la carte
  port (clk, rst : in std_logic;
        dixiemes : out natural range 0 to 9;
        secondes : out natural range 0 to 59);
end entity;

architecture rtl of chrono is
  signal tic, seconde : std_logic;
begin
  -- UNE SEULE horloge partout ; les compteurs se passent des autorisations
  diviseur : entity work.compteur generic map (F_HORLOGE / 10) port map (clk, rst, '1', open, tic);
  dix      : entity work.compteur generic map (10) port map (clk, rst, tic, dixiemes, seconde);
  sec      : entity work.compteur generic map (60) port map (clk, rst, seconde, secondes, open);
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini : std_logic := '0';
  signal rst       : std_logic := '1';
  signal d         : natural range 0 to 9;
  signal s         : natural range 0 to 59;
begin
  clk <= not clk after 500 us when fini = '0' else '0';   -- on triche : 1 kHz, pour simuler vite
  circuit : entity work.chrono generic map (1000) port map (clk, rst, d, s);
  process
  begin
    wait until rising_edge(clk); wait until falling_edge(clk); rst <= '0';
    for i in 1 to 4 loop
      wait for 17_300 ms;
      report "affiche " & integer'image(s) & "," & integer'image(d) & " s";
    end loop;
    fini <= '1'; wait;
  end process;
end architecture;
