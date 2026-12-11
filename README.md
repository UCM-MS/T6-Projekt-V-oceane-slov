# V oceáne slov

**V oceáne slov** je 2D vzdelávacia hra v Godote, v ktorej hráč ako žralok objavuje podmorský svet a precvičuje si písanie **i, í, y, ý** po obojakých spoluhláskach.

## Čo hra ponúka

- **Tutoriál** v hlavnom menu. Vyskúšaš si plávanie, uvidíš príklad s dvojicou *byť* a *biť* a odpovieš na otázku pri rybe. Po správnej odpovedi môžeš tlačidlom **Vstúpiť do vody** rovno začať ponor.
- **Voľné plávanie** po generovanej mape s plytčinami, členitým dnom a jaskyňami. Mapa sa pri každom ponore poskladá inak. Žralok môže vyskočiť nad hladinu a pri dopade spraví šplech.
- **Morské tvory** rozmiestnené po celej mape. V každom úseku plávajú dve ryby a jedna medúza a po dne chodí jeden krab.
- **Výprava za pokladom.** Na mape sa objaví potopený vrak. Pri ňom odpovieš na tri otázky z kapitánovho denníka a aspoň dve musia byť správne. Potom sa ukáže poloha pokladu, ktorý leží na dne ako mapa, často v jaskyni. Pri ňom treba zodpovedať správne všetky tri otázky. Ak sa úloha nepodarí, môžeš ju skúsiť ešte raz. Po druhom neúspechu sa vrak aj poklad presunú na iné miesto. Za splnenú výpravu dostaneš perlu a 5 bonusových bodov. Na minimape vidíš okolie žraloka. Keď je cieľ ďalej, šípka na okraji ukazuje smer k vraku alebo pokladu.
- **Pravopisné otázky** sa otvoria, keď žralok dopláva k tvorovi. Po odpovedi hra ukáže správny tvar a vysvetlenie. Po stlačení tlačidla na pokračovanie žralok pri správnej odpovedi tvora zhltne a pri nesprávnej tvor utečie. Potom sa objaví na inom mieste.
- **Slovník s 251 položkami v JSON-e.** Obsahuje vybrané a príbuzné slová aj slová s mäkkým `i` alebo `í`. Pri dvojiciach ako *byť* a *biť* pomáha významová nápoveda. Každá položka má pole `difficulty`: `easy` pre bežné slová (75), `medium` pre odvodené slová, predpony a náročnejší zápis (140), `hard` pre významové chytáky a málo známe výrazy (36). Zaradenie vychádza z konkrétneho slova a otázky, preto napríklad *byť* patrí do `hard` a bežné prevzaté slovo *video* do `easy`.
- **Výber skupín a obtiažností v nastaveniach.** Hráč si môže zapnúť skupiny **b, m, p, r, s, v, z** a ľubovoľnú kombináciu obtiažností **Easy, Medium, Hard**. Musí zostať vybraná aspoň jedna spoluhláska a jedna obtiažnosť. Predvolene sú zapnuté všetky a výber sa uloží aj po vypnutí hry. Filter platí pre otázky pri tvoroch aj vo výprave za pokladom; tutoriál má vlastný pevný príklad. V nastaveniach sa dá zapnúť aj zobrazenie na celú obrazovku.
- **Zvuky.** V menu aj počas ponoru hrá na pozadí šum vody. Žralok pri zhltnutí tvora chrumne, kraby a medúzy majú vlastné zvuky. Hlasitosť zvukových efektov a vody sa nastavuje zvlášť v nastaveniach aj v pauze.
- **Opakovanie slov, v ktorých hráč chybuje.** Hra ich počas spustenia ponúka častejšie, kým hráč dané slovo dvakrát správne nezodpovie bez ďalšej chyby v ňom.

Ponor nemá časový limit ani povinný počet otázok. Hra priebežne zobrazuje počet odpovedí a skóre. Po splnení výpravy alebo po návrate do hlavného menu zobrazí prehľad ponoru so slovami, pri ktorých hráč chyboval, podľa spoluhlások. Ak bola výprava splnená, prehľad ukáže aj získanú odmenu. Tlačidlom **Hrať znova** sa dá hneď začať nový ponor.

## Ovládanie

| Akcia | Ovládanie |
|---|---|
| Plávanie | `WASD`, šípky alebo myš |
| Nastavenie cieľa | Krátke kliknutie ľavým tlačidlom |
| Sledovanie kurzora | Podržanie ľavého tlačidla |
| Výskok | Rozplávaj sa smerom k hladine klávesnicou alebo nasmeruj žraloka myšou nad hladinu |
| Odpoveď | Kláves `i`, `í`, `y`, `ý` alebo kliknutie na možnosť |
| Pauza a návrat do hlavného menu | `Esc` alebo tlačidlo **Pauza** |

## Spustenie

V **Godote 4.7** importuj projekt cez `project/game/project.godot` a spusti ho klávesom `F5`.
