# V oceáne slov

**V oceáne slov** je 2D vzdelávacia hra v Godote, v ktorej hráč ako žralok objavuje podmorský svet a precvičuje si písanie **i, í, y, ý** po obojakých spoluhláskach.

## Čo hra ponúka

- **Tutoriál** v hlavnom menu. Vyskúšaš si plávanie, uvidíš príklad s dvojicou *byť* a *biť* a odpovieš na otázku pri rybe. Po správnej odpovedi môžeš tlačidlom **Vstúpiť do vody** rovno začať ponor.
- **Voľné plávanie** po generovanej mape s plytčinami, členitým dnom a jaskyňami. Mapa sa pri každom ponore poskladá inak. Žralok môže vyskočiť nad hladinu a pri dopade spraví šplech.
- **Morské tvory** rozmiestnené po celej mape. V každom úseku plávajú dve ryby a jedna medúza a po dne chodí jeden krab. V jaskyniach je krabov viac.
- **Výprava za pokladom.** Na mape sa objaví potopený vrak. Pri ňom odpovieš na tri otázky z kapitánovho denníka a aspoň dve musia byť správne. Potom sa ukáže poloha pokladu, ktorý leží na dne ako mapa, často v jaskyni. Pri ňom treba zodpovedať správne všetky tri otázky. Ak sa úloha nepodarí, môžeš ju skúsiť ešte raz. Po druhom neúspechu sa vrak aj poklad presunú na iné miesto. Za splnenú výpravu dostaneš perlu a 5 bonusových bodov. Na minimape vidíš okolie žraloka. Keď je cieľ ďalej, šípka na okraji ukazuje smer k vraku alebo pokladu.
- **Ukazovateľ hladu.** Ak žralok 3 sekundy nič nezje, začne hladnúť. Tvor zjedený po správnej odpovedi ukazovateľ doplní. Počas otázky a pauzy sa nemíňa. Keď klesne na nulu, ponor sa skončí prehľadom a hráč môže začať znova. Hodnoty sú v `hunger_bar.gd` a `large_dive.gd`.
- **Sushi.** Za päť správnych odpovedí po sebe sa pri žralokovi objaví sushi. Stačí do neho vplávať a ukazovateľ hladu sa doplní na maximum. Séria platí aj cez otázky vo výprave, chyba ju vynuluje. Sushi leží aj v jaskyniach a minútu po zjedení sa tam objaví nové.
- **Pufferfish.** Keď sa žralok priblíži, nafúkne sa. Nafúknutá pichá: nedá sa zjesť, odhodí žraloka a uberie z ukazovateľa hladu. Po chvíli sa unaví, sfúkne a vtedy je to bezpečná desiata bez otázky.
- **Ponorka** občas prepláva pri hladine a strieľa na žraloka torpéda. Letia rovno, dá sa im uhnúť, vyskočiť nad hladinu alebo sa schovať za skalu. Zásah uberie z ukazovateľa hladu. Hodnoty pufferfish a torpéd sú na začiatku `ocean_life.gd`.
- **Otázky** sa otvoria, keď žralok dopláva k tvorovi. Po odpovedi hra ukáže správny tvar a vysvetlenie. Po stlačení tlačidla na pokračovanie žralok pri správnej odpovedi tvora zhltne a pri nesprávnej tvor utečie. Potom sa objaví na inom mieste.
- **Slovník s 251 položkami v JSON-e.** Obsahuje vybrané a príbuzné slová aj slová s mäkkým `i` alebo `í`. Pri dvojiciach ako *byť* a *biť* pomáha významová nápoveda. Každá položka má pole `difficulty`: `easy` pre bežné slová (75), `medium` pre odvodené slová, predpony a náročnejší zápis (140), `hard` pre významové chytáky a málo známe výrazy (36). Zaradenie vychádza z konkrétneho slova a otázky, preto napríklad *byť* patrí do `hard` a bežné prevzaté slovo *video* do `easy`.
- **Výber kategórií a obtiažností v nastaveniach.** Hráč si môže zapnúť pôvodné skupiny **b, m, p, r, s, v, z**, vlastné kategórie a ľubovoľnú kombináciu obtiažností **Easy, Medium, Hard**. Na ponor treba aspoň jednu kategóriu a obtiažnosť s dostupnými otázkami. Predvolene sú zapnuté všetky dostupné kategórie a výber sa uloží aj po vypnutí hry. Filter platí pre otázky pri tvoroch aj vo výprave za pokladom; tutoriál má vlastný pevný príklad. V nastaveniach sa dá zapnúť aj zobrazenie na celú obrazovku.
- **Import / export JSON** v hlavnom menu. Sady otázok sa upravujú v samostatnom offline editore.
- **Zvuky.** V menu aj počas ponoru hrá na pozadí šum vody. Žralok pri zhltnutí tvora chrumne, kraby a medúzy majú vlastné zvuky. Hlasitosť zvukových efektov a vody sa nastavuje zvlášť v nastaveniach aj v pauze.
- **Opakovanie otázok, v ktorých hráč chybuje.** Hra ich počas spustenia ponúka častejšie, kým hráč danú otázku dvakrát správne nezodpovie bez ďalšej chyby v ňom.

Ponor nemá časový limit ani povinný počet otázok. Hra priebežne zobrazuje počet odpovedí a skóre. Po splnení výpravy alebo po návrate do hlavného menu zobrazí prehľad ponoru s otázkami, pri ktorých hráč chyboval, podľa kategórií. Ak bola výprava splnená, prehľad ukáže aj získanú odmenu. Tlačidlom **Hrať znova** sa dá hneď začať nový ponor.

## Ovládanie

| Akcia | Ovládanie |
|---|---|
| Plávanie | `WASD`, šípky alebo myš |
| Nastavenie cieľa | Krátke kliknutie ľavým tlačidlom |
| Sledovanie kurzora | Podržanie ľavého tlačidla |
| Výskok | Rozplávaj sa smerom k hladine klávesnicou alebo nasmeruj žraloka myšou nad hladinu |
| Odpoveď | Klikni na možnosť alebo pri jednoznakovej odpovedi stlač príslušný kláves |
| Pauza a návrat do hlavného menu | `Esc` alebo tlačidlo **Pauza** |

## Spustenie

V **Godote 4.8** importuj projekt cez `project/game/project.godot` a spusti ho klávesom `F5`.

## Vlastné otázky

[Editor](project/editor/editor.html) stačí otvoriť v prehliadači. Funguje aj bez internetu. Môžeš začať s prázdnou sadou alebo si cez **Otvoriť JSON** načítať [vybrané slová](project/game/selected_words.json) či [ukážku z matematiky](project/editor/matematika.json).

Pri doplňovačke označ vynechanú časť jedným podčiarkovníkom, napríklad `Chcem b_ť kapitánom lode.` Pri klasickej otázke napíš celé zadanie. V oboch prípadoch zadaj štyri rôzne odpovede, označ správnu a dopíš nápovedu aj vysvetlenie. Na každú odpoveď sú v hre dva riadky. Náhľad v editore sa môže mierne líšiť, preto hra pri importe ešte raz skontroluje, či sa text zmestí.

Pred zatvorením editora klikni na **Exportovať JSON**. Tlačidlo **Uložiť otázku** uloží zmeny len do otvorenej sady v prehliadači.

### Ako poslať hru žiakom

Na precvičovanie pôvodných 251 slov stačí žiakom poslať samotnú hru. Ak má trieda precvičovať inú sadu, prilož k hre súbor `questions.json`. Na Windowse patrí do rovnakého priečinka ako `.exe`, na Macu vedľa rozbalenej aplikácie `.app`. Hra si otázky načíta pri spustení.

Sadu môžeš vymeniť aj priamo v menu cez **Import / export JSON**. Hra si importovanú sadu zapamätá aj po vypnutí. Táto zmena platí len na danom počítači. Prázdne a skryté kategórie sa v nastaveniach nezobrazia. Tutoriál má vždy vlastnú otázku.

### Formát JSON

Štruktúru JSON vidno v [ukážke s tromi otázkami](project/editor/matematika.json). Doplňovačky majú typ `fill_blank`, ostatné otázky `multiple_choice`. Každá otázka má v rámci sady jedinečné ID. Hodnota `answer` sa musí presne zhodovať s jednou z možností v `options`.

Hra aj editor načítajú pôvodný slovník aj verziu 1. Pri exporte už používajú verziu 2. Súbor môže mať najviac 5 MB, 100 kategórií a spolu 10 000 otázok.

## Export hry

V Godote sú pripravené exporty `Windows Desktop` a `macOS`. Ak hru pre Mac exportuješ z Windowsu, vyber formát ZIP, aby sa zachovali práva na spustenie.
