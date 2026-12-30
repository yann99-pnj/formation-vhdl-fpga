-- Une file d'attente (FIFO) dans une memoire de la puce.
library ieee;
use ieee.std_logic_1164.all;

entity fifo is
  generic (LARGEUR : positive := 8; PROFONDEUR : positive := 16);
  port (clk, rst      : in  std_logic;
        ecrire, lire  : in  std_logic;
        entree        : in  std_logic_vector(LARGEUR - 1 downto 0);
        sortie        : out std_logic_vector(LARGEUR - 1 downto 0);
        pleine, vide  : out std_logic);
end entity;

architecture rtl of fifo is
  type memoire is array (0 to PROFONDEUR - 1) of std_logic_vector(LARGEUR - 1 downto 0);
  signal m    : memoire;
  signal e, l : natural range 0 to PROFONDEUR - 1 := 0;
  signal n    : natural range 0 to PROFONDEUR := 0;
begin
  pleine <= '1' when n = PROFONDEUR else '0';
  vide   <= '1' when n = 0 else '0';

  process (clk)
    variable ok_e, ok_l : boolean;
  begin
    if rising_edge(clk) then
      ok_e := ecrire = '1' and n < PROFONDEUR;
      ok_l := lire = '1' and n > 0;
      if ok_e then m(e) <= entree; e <= (e + 1) mod PROFONDEUR; end if;
      if ok_l then sortie <= m(l); l <= (l + 1) mod PROFONDEUR; end if;
      if ok_e and not ok_l then n <= n + 1; elsif ok_l and not ok_e then n <= n - 1; end if;
      if rst = '1' then e <= 0; l <= 0; n <= 0; end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini, w, r, plein, vide : std_logic := '0';
  signal rst : std_logic := '1';
  signal d, q : std_logic_vector(7 downto 0) := (others => '0');
begin
  clk <= not clk after 5 ns when fini = '0' else '0';
  circuit : entity work.fifo port map (clk, rst, w, r, d, q, plein, vide);
  process
    variable g1, g2 : positive := 7;
    variable x, debit : real;
    variable envoye, recu, pleins, vides : natural := 0;
    variable lu : boolean;
  begin
    wait until falling_edge(clk); rst <= '0';
    for k in 1 to 100_000 loop                            -- ecritures et lectures au hasard
      debit := 0.8 when (k / 200) mod 2 = 0 else 0.2;      -- par vagues, pour remplir et vider
      uniform(g1, g2, x); w <= '1' when x < debit else '0';
      uniform(g1, g2, x); r <= '1' when x < 1.0 - debit else '0';
      d <= std_logic_vector(to_unsigned(envoye mod 251, 8));
      wait for 1 ns;
      if w = '1' and plein = '0' then envoye := envoye + 1; end if;
      lu := r = '1' and vide = '0';
      if plein = '1' then pleins := pleins + 1; end if;
      if vide = '1' then vides := vides + 1; end if;
      wait until falling_edge(clk);
      if lu then
        assert to_integer(unsigned(q)) = recu mod 251 report "donnee perdue ou melangee" severity error;
        recu := recu + 1;
      end if;
    end loop;
    report "envoyes " & integer'image(envoye) & ", recus dans l'ordre " & integer'image(recu) & ", encore dedans " & integer'image(envoye - recu);
    report "file pleine " & integer'image(pleins) & " fois, vide " & integer'image(vides) & " fois : les deux limites sont testees";
    fini <= '1'; wait;
  end process;
end architecture;
