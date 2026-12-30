-- Addition signee sur 8 bits : version simple (elle deborde) et version saturee.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity calcul is
  port (a, b          : in  signed(7 downto 0);
        simple, sature : out signed(7 downto 0));
end entity;

architecture rtl of calcul is
  signal somme : signed(8 downto 0);                    -- un bit de plus : aucun debordement possible
begin
  somme  <= resize(a, 9) + resize(b, 9);
  simple <= somme(7 downto 0);
  sature <= to_signed( 127, 8) when somme >  127 else
            to_signed(-128, 8) when somme < -128 else
            somme(7 downto 0);
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity banc is end entity;

architecture test of banc is
  signal a, b, p, s : signed(7 downto 0) := (others => '0');
begin
  circuit : entity work.calcul port map (a, b, p, s);

  process
    variable vrai, faux : integer := 0;
  begin
    a <= to_signed(100, 8); b <= to_signed(50, 8); wait for 1 ns;
    report "100 + 50 : simple = " & integer'image(to_integer(p)) & ", sature = " & integer'image(to_integer(s));

    for i in -128 to 127 loop                           -- toutes les combinaisons : 65 536
      for j in -128 to 127 loop
        a <= to_signed(i, 8); b <= to_signed(j, 8);
        wait for 1 ns;
        vrai := i + j;
        if vrai > 127 then vrai := 127; elsif vrai < -128 then vrai := -128; end if;
        assert to_integer(s) = vrai report "erreur de saturation" severity error;
        if to_integer(p) /= i + j then faux := faux + 1; end if;
      end loop;
    end loop;
    report "65536 additions : la version saturee est toujours juste, la simple deborde " & integer'image(faux) & " fois";
    wait;
  end process;
end architecture;
