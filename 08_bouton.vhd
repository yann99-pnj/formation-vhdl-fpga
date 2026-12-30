-- Bouton : deux bascules pour synchroniser, puis un anti-rebond, puis un front.
library ieee;
use ieee.std_logic_1164.all;

entity bouton is
  generic (STABLE : positive := 1_000_000);              -- 20 ms a 50 MHz
  port (clk, brut : in std_logic; propre, appui : out std_logic);
end entity;

architecture rtl of bouton is
  signal sync : std_logic_vector(1 downto 0) := "00";
  signal p    : std_logic := '0';
  signal n    : natural range 0 to STABLE - 1 := 0;
begin
  process (clk)
  begin
    if rising_edge(clk) then
      sync  <= sync(0) & brut;                           -- seule la seconde bascule est lue
      appui <= '0';
      if sync(1) = p then
        n <= 0;                                          -- rien de neuf
      elsif n = STABLE - 1 then
        p <= sync(1); n <= 0; appui <= sync(1);          -- stable assez longtemps : on accepte
      else
        n <= n + 1;
      end if;
    end if;
  end process;
  propre <= p;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini, b, p, a : std_logic := '0';
  signal fronts_bruts, appuis : natural := 0;
begin
  clk <= not clk after 5 us when fini = '0' else '0';    -- 100 kHz pour simuler vite
  circuit : entity work.bouton generic map (2000) port map (clk, b, p, a);
  fronts_bruts <= fronts_bruts + 1 when rising_edge(b);
  appuis       <= appuis + 1 when rising_edge(clk) and a = '1';
  process
    type durees is array (natural range <>) of time;
    constant rebonds : durees := (300 us, 120 us, 700 us, 90 us, 1100 us, 230 us, 400 us, 60 us);
  begin
    for n in 1 to 5 loop                                 -- cinq appuis qui rebondissent
      for i in rebonds'range loop b <= not b; wait for rebonds(i); end loop;
      b <= '1'; wait for 100 ms;
      for i in rebonds'range loop b <= not b; wait for rebonds(i); end loop;
      b <= '0'; wait for 100 ms;
    end loop;
    report "appuis reels : 5   fronts sur le fil : " & integer'image(fronts_bruts) & "   appuis comptes : " & integer'image(appuis);
    fini <= '1'; wait;
  end process;
end architecture;
