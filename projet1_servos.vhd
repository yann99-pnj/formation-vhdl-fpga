-- Six servomoteurs commandes en parallele. Chaque position va de 0 a 1000, pour 1,0 a 2,0 ms.
library ieee;
use ieee.std_logic_1164.all;

package bras is
  type positions is array (natural range <>) of natural range 0 to 1000;
end package;

library ieee;
use ieee.std_logic_1164.all;
use work.bras.all;

entity servos is
  generic (F_MHZ : positive := 50; NB : positive := 6; PAS : positive := 10);
  port (clk, rst : in  std_logic;
        consigne : in  positions(0 to NB - 1);
        pwm      : out std_logic_vector(NB - 1 downto 0));
end entity;

architecture rtl of servos is
  signal us      : natural range 0 to F_MHZ - 1 := 0;
  signal t       : natural range 0 to 19_999 := 0;          -- microsecondes dans la trame de 20 ms
  signal actuel  : positions(0 to NB - 1) := (others => 500);
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if us = F_MHZ - 1 then
        us <= 0;
        if t = 19_999 then
          t <= 0;
          for i in actuel'range loop                        -- une rampe : pas plus de PAS par trame
            if    actuel(i) + PAS < consigne(i) then actuel(i) <= actuel(i) + PAS;
            elsif actuel(i) > consigne(i) + PAS then actuel(i) <= actuel(i) - PAS;
            else  actuel(i) <= consigne(i);
            end if;
          end loop;
        else
          t <= t + 1;
        end if;
      else
        us <= us + 1;
      end if;
      for i in pwm'range loop                               -- six comparateurs, pas une boucle dans le temps
        pwm(i) <= '1' when t < 1000 + actuel(i) else '0';
      end loop;
      if rst = '1' then us <= 0; t <= 0; actuel <= (others => 500); pwm <= (others => '0'); end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use work.bras.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini : std_logic := '0';
  signal rst : std_logic := '1';
  signal c   : positions(0 to 5) := (0, 200, 400, 600, 800, 1000);
  signal p   : std_logic_vector(5 downto 0);
  type temps is array (0 to 5) of time;
  signal largeur : temps := (others => 0 ns);
begin
  clk <= not clk after 125 ns when fini = '0' else '0';     -- 4 MHz pour simuler vite
  circuit : entity work.servos generic map (F_MHZ => 4) port map (clk, rst, c, p);

  mesure : for i in 0 to 5 generate
    process
      variable t0 : time;
    begin
      wait until rising_edge(p(i)); t0 := now;
      wait until falling_edge(p(i)); largeur(i) <= now - t0;
    end process;
  end generate;

  process
    procedure voir(titre : string) is
    begin
      report titre & integer'image(largeur(0) / 1 us) & " " & integer'image(largeur(1) / 1 us) & " " & integer'image(largeur(2) / 1 us) & " "
           & integer'image(largeur(3) / 1 us) & " " & integer'image(largeur(4) / 1 us) & " " & integer'image(largeur(5) / 1 us) & " us";
    end procedure;
  begin
    wait for 1 us; rst <= '0';
    wait for 10 ms;  voir("trame 1    : ");
    wait for 200 ms; voir("trame 11   : ");
    wait for 1 sec;  voir("trame 61   : ");
    for i in 0 to 5 loop
      assert abs(largeur(i) - (1000 + 200 * i) * 1 us) < 1 us report "largeur fausse" severity error;
    end loop;
    fini <= '1'; wait;
  end process;
end architecture;
