-- Decodeur pour afficheur 7 segments : un chiffre entre, sept LED sortent.
library ieee;
use ieee.std_logic_1164.all;

entity afficheur is
  port (chiffre : in  std_logic_vector(3 downto 0);
        seg     : out std_logic_vector(6 downto 0));   -- g f e d c b a, 1 = allume
end entity;

architecture table of afficheur is
begin
  with chiffre select seg <=
    "0111111" when "0000",  "0000110" when "0001",
    "1011011" when "0010",  "1001111" when "0011",
    "1100110" when "0100",  "1101101" when "0101",
    "1111101" when "0110",  "0000111" when "0111",
    "1111111" when "1000",  "1101111" when "1001",
    "1000000" when others;                             -- un tiret pour tout le reste
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity banc is end entity;

architecture test of banc is
  signal ch  : std_logic_vector(3 downto 0) := "0000";
  signal seg : std_logic_vector(6 downto 0);
  function si(b : std_logic; c : character) return character is
  begin
    if b = '1' then return c; else return ' '; end if;
  end function;
begin
  circuit : entity work.afficheur port map (ch, seg);

  process
    variable l1, l2, l3 : line;
  begin
    for i in 0 to 10 loop
      ch <= std_logic_vector(to_unsigned(i, 4));
      wait for 10 ns;
      write(l1, ' ' & si(seg(0), '_') & "   ");
      write(l2, si(seg(5), '|') & si(seg(6), '_') & si(seg(1), '|') & "  ");
      write(l3, si(seg(4), '|') & si(seg(3), '_') & si(seg(2), '|') & "  ");
    end loop;
    writeline(output, l1); writeline(output, l2); writeline(output, l3);
    wait;
  end process;
end architecture;
