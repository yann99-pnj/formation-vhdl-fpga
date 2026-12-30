-- Serrure a trois boutons : le code est B, A, C. Une erreur, et on recommence.
library ieee;
use ieee.std_logic_1164.all;

entity serrure is
  port (clk, rst : in  std_logic;
        a, b, c  : in  std_logic;            -- impulsions d'un coup d'horloge
        ouvre    : out std_logic);
end entity;

architecture rtl of serrure is
  type etat_t is (ATTENTE, RECU_B, RECU_BA, OUVERTE);
  signal etat, suivant : etat_t;
begin
  -- 1. la memoire de l'etat
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then etat <= ATTENTE; else etat <= suivant; end if;
    end if;
  end process;

  -- 2. le choix de l'etat suivant : purement combinatoire
  process (all)
  begin
    suivant <= etat;                         -- valeur par defaut : aucun verrou involontaire
    case etat is
      when ATTENTE => if b then suivant <= RECU_B; end if;
      when RECU_B  => if a then suivant <= RECU_BA; elsif c then suivant <= ATTENTE; end if;
      when RECU_BA => if c then suivant <= OUVERTE; elsif b then suivant <= RECU_B; elsif a then suivant <= ATTENTE; end if;
      when OUVERTE => if a or b or c then suivant <= ATTENTE; end if;
    end case;
  end process;

  -- 3. la sortie ne depend que de l'etat : machine de Moore
  ouvre <= '1' when etat = OUVERTE else '0';
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity banc is end entity;

architecture test of banc is
  signal clk, fini, a, b, c, o : std_logic := '0';
  signal rst : std_logic := '1';
begin
  clk <= not clk after 5 ns when fini = '0' else '0';
  circuit : entity work.serrure port map (clk, rst, a, b, c, o);
  process
    procedure essai(code : string; attendu : std_logic) is
    begin
      rst <= '1'; wait until falling_edge(clk); rst <= '0';
      for i in code'range loop
        a <= '1' when code(i) = 'A' else '0';
        b <= '1' when code(i) = 'B' else '0';
        c <= '1' when code(i) = 'C' else '0';
        wait until falling_edge(clk);
        a <= '0'; b <= '0'; c <= '0';
        wait until falling_edge(clk);
      end loop;
      assert o = attendu report "ERREUR avec " & code severity error;
      report code & " : ouvre = " & to_string(o);
    end procedure;
  begin
    essai("BAC", '1');  essai("ABC", '0');  essai("BBAC", '1');
    essai("BABAC", '1'); essai("BCAC", '0'); essai("BACA", '0');
    fini <= '1'; wait;
  end process;
end architecture;
