-- Un registre de 4 bits, avec remise a zero et autorisation.
library ieee;
use ieee.std_logic_1164.all;

entity registre is
  port (clk, rst, en : in  std_logic;
        d            : in  std_logic_vector(3 downto 0);
        q            : out std_logic_vector(3 downto 0));
end entity;

architecture rtl of registre is
begin
  process (clk)
  begin
    if rising_edge(clk) then              -- tout se passe au front montant, et seulement la
      if rst = '1' then
        q <= "0000";
      elsif en = '1' then
        q <= d;
      end if;                             -- sinon : q garde sa valeur, c'est la memoire
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini : std_logic := '0';
  signal rst, en   : std_logic := '0';
  signal d, q      : std_logic_vector(3 downto 0) := "0000";
begin
  clk <= not clk after 5 ns when fini = '0' else '0';   -- horloge a 100 MHz
  circuit : entity work.registre port map (clk, rst, en, d, q);

  process
    procedure voir(t : string) is
    begin report "q = " & to_string(q) & "   " & t; end procedure;
  begin
    wait for 1 ns;                            voir("avant tout front : inconnu");
    rst <= '1'; wait until rising_edge(clk); wait for 1 ns;  voir("remise a zero");
    rst <= '0'; d <= "1010"; wait for 2 ns;   voir("d a change, mais pas encore de front");
    wait until rising_edge(clk); wait for 1 ns; voir("un front, mais en = 0");
    en <= '1'; wait until rising_edge(clk); wait for 1 ns;   voir("front avec en = 1 : copie");
    fini <= '1'; wait;
  end process;
end architecture;
