-- Liaison serie : emetteur et recepteur, 8 bits, un bit de stop.
library ieee;
use ieee.std_logic_1164.all;

entity emetteur is
  generic (DIVISEUR : positive := 434);                     -- 50 MHz / 115200
  port (clk, rst, envoyer : in std_logic;
        octet : in std_logic_vector(7 downto 0);
        tx : out std_logic; occupe : out std_logic);
end entity;

architecture rtl of emetteur is
  signal trame : std_logic_vector(9 downto 0) := (others => '1');
  signal reste : natural range 0 to 10 := 0;
  signal n     : natural range 0 to DIVISEUR - 1 := 0;
begin
  tx     <= trame(0);
  occupe <= '1' when reste > 0 else '0';
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then trame <= (others => '1'); reste <= 0;
      elsif reste = 0 then
        if envoyer = '1' then trame <= '1' & octet & '0'; reste <= 10; n <= 0; end if;
      elsif n = DIVISEUR - 1 then
        n <= 0; reste <= reste - 1; trame <= '1' & trame(9 downto 1);
      else n <= n + 1;
      end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;

entity recepteur is
  generic (DIVISEUR : positive := 434);
  port (clk, rst, rx : in std_logic;
        octet : out std_logic_vector(7 downto 0);
        pret, erreur : out std_logic);                      -- une impulsion d'un coup d'horloge
end entity;

architecture rtl of recepteur is
  type etat_t is (REPOS, DEPART, BITS, STOP);
  signal etat : etat_t := REPOS;
  signal sync : std_logic_vector(1 downto 0) := "11";
  signal r    : std_logic_vector(7 downto 0);
  signal n    : natural range 0 to DIVISEUR - 1 := 0;
  signal k    : natural range 0 to 7 := 0;
begin
  octet <= r;
  process (clk)
  begin
    if rising_edge(clk) then
      sync <= sync(0) & rx;
      pret <= '0'; erreur <= '0';
      n <= n + 1 when n < DIVISEUR - 1 else 0;
      case etat is
        when REPOS  => n <= 0; if sync(1) = '0' then etat <= DEPART; end if;
        when DEPART =>                                      -- verifier au milieu du bit de start
          if n = DIVISEUR / 2 then
            n <= 0; k <= 0;
            if sync(1) = '0' then etat <= BITS; else etat <= REPOS; end if;
          end if;
        when BITS =>
          if n = DIVISEUR - 1 then
            r <= sync(1) & r(7 downto 1);                   -- le bit de poids faible arrive en premier
            if k = 7 then etat <= STOP; else k <= k + 1; end if;
          end if;
        when STOP =>
          if n = DIVISEUR - 1 then
            pret <= sync(1); erreur <= not sync(1); etat <= REPOS;
          end if;
      end case;
      if rst = '1' then etat <= REPOS; end if;
    end if;
  end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity banc is end entity;

architecture test of banc is
  signal clk_e, clk_r, fini, envoyer, tx, occupe, pret, erreur : std_logic := '0';
  signal rst : std_logic := '1';
  signal o, q : std_logic_vector(7 downto 0) := (others => '0');
  signal ecart : integer := 0;                              -- en milliemes
  signal bons, faux, erreurs : natural := 0;
begin
  clk_e <= not clk_e after 10 ns when fini = '0' else '0';
  clk_r <= not clk_r after 10 ns * (1000 + ecart) / 1000 when fini = '0' else '0';
  e : entity work.emetteur  generic map (87) port map (clk_e, rst, envoyer, o, tx, occupe);
  r : entity work.recepteur generic map (87) port map (clk_r, rst, tx, q, pret, erreur);

  process (clk_r)
  begin
    if rising_edge(clk_r) then
      if rst = '1' then bons <= 0; faux <= 0; erreurs <= 0;
      elsif pret = '1' then if q = o then bons <= bons + 1; else faux <= faux + 1; end if;
      elsif erreur = '1' then erreurs <= erreurs + 1;
      end if;
    end if;
  end process;

  process
    type liste is array (natural range <>) of integer;
    constant ecarts : liste := (0, 20, -20, 40, 70, -70);
  begin
    for i in ecarts'range loop
      ecart <= ecarts(i); rst <= '1'; wait for 1 us; rst <= '0'; wait for 1 us;
      for v in 0 to 255 loop
        wait until falling_edge(clk_e); o <= std_logic_vector(to_unsigned(v, 8)); envoyer <= '1';
        wait until falling_edge(clk_e); envoyer <= '0';
        wait until occupe = '0'; wait for 3 us;
      end loop;
      report "ecart d'horloge " & integer'image(ecarts(i) / 10) & " % : " & integer'image(bons) & " octets justes, " & integer'image(faux) & " faux, " & integer'image(erreurs) & " erreurs de trame";
    end loop;
    fini <= '1'; wait;
  end process;
end architecture;
