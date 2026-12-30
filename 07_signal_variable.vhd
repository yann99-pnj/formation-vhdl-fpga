-- La meme suite d'instructions, avec des signaux puis avec des variables.
library ieee;
use ieee.std_logic_1164.all;

entity decalage is
  port (clk, e : in std_logic; s_signal, s_variable : out std_logic);
end entity;

architecture rtl of decalage is
  signal r1, r2 : std_logic := '0';
begin
  avec_signaux : process (clk)
  begin
    if rising_edge(clk) then
      r1 <= e;
      r2 <= r1;                              -- lit l'ANCIENNE valeur de r1
      s_signal <= r2;                        -- trois bascules en file
    end if;
  end process;

  avec_variables : process (clk)
    variable v1, v2 : std_logic := '0';
  begin
    if rising_edge(clk) then
      v1 := e;
      v2 := v1;                              -- lit la NOUVELLE valeur de v1
      s_variable <= v2;                      -- une seule bascule
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini, e : std_logic := '0';
  signal s, v : std_logic := '0';
begin
  clk <= not clk after 5 ns when fini = '0' else '0';
  circuit : entity work.decalage port map (clk, e, s, v);
  process
  begin
    for i in 0 to 1 loop wait until falling_edge(clk); end loop;
    e <= '1';
    for i in 1 to 4 loop
      wait until falling_edge(clk);
      report "front " & integer'image(i) & " apres le changement : signaux " & to_string(s) & "   variables " & to_string(v);
    end loop;
    fini <= '1'; wait;
  end process;
end architecture;
