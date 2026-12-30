-- Trois capteurs votent : la sortie suit la majorite.
library ieee;
use ieee.std_logic_1164.all;

entity vote is                                  -- le boitier : ce qu'on voit de l'exterieur
  port (a, b, c : in  std_logic;
        s       : out std_logic);
end entity;

architecture portes of vote is                  -- le contenu : comment c'est fait
begin
  s <= (a and b) or (a and c) or (b and c);
end architecture;

-- ---------- banc de test : il n'ira jamais dans la puce ----------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity banc is end entity;

architecture test of banc is
  signal e : std_logic_vector(2 downto 0) := "000";
  signal s : std_logic;
begin
  circuit : entity work.vote port map (a => e(2), b => e(1), c => e(0), s => s);

  process
  begin
    for i in 0 to 7 loop
      e <= std_logic_vector(to_unsigned(i, 3));
      wait for 10 ns;                           -- laisser le circuit repondre
      report "a b c = " & to_string(e) & "   s = " & to_string(s);
    end loop;
    wait;                                       -- fin : ce processus s'endort pour toujours
  end process;
end architecture;
