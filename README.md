# V oceáne slov

**V oceáne slov** je 2D vzdelávacia hra v Godote, v ktorej hráč ako žralok objavuje podmorský svet a precvičuje si písanie **i, í, y, ý** po obojakých spoluhláskach.

## Čo hra ponúka

- **Tutoriál** v hlavnom menu. Vyskúšaš si plávanie, uvidíš príklad s dvojicou *byť* a *biť* a odpovieš na otázku pri rybe. Po správnej odpovedi môžeš tlačidlom **Vstúpiť do vody** rovno začať ponor.
- **Voľné plávanie** po generovanej mape s plytčinami, členitým dnom a jaskyňami. Mapa sa pri každom ponore poskladá inak. Žralok môže vyskočiť nad hladinu a pri dopade spraví šplech.
- **Morské tvory** rozmiestnené po celej mape. V každom úseku plávajú dve ryby a jedna medúza a po dne chodí jeden krab.
- **Výprava za pokladom.** Na mape sa objaví potopený vrak. Pri ňom odpovieš na tri otázky z kapitánovho denníka a aspoň dve musia byť správne. Potom sa ukáže poloha pokladu, ktorý leží na dne ako mapa, často v jaskyni. Pri ňom treba zodpovedať správne všetky tri otázky. Ak sa úloha nepodarí, môžeš ju skúsiť ešte raz. Po druhom neúspechu sa vrak aj poklad presunú na iné miesto. Za splnenú výpravu dostaneš perlu a 5 bonusových bodov. Na minimape vidíš okolie žraloka. Keď je cieľ ďalej, šípka na okraji ukazuje smer k vraku alebo pokladu.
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

## Offline editor a distribúcia

1. Otvor [editor.html](project/editor/editor.html) v prehliadači. Funguje aj bez internetu. Otvor [pôvodných 251 otázok](project/game/selected_words.json), [ukážkovú matematiku](project/editor/matematika.json) alebo vytvor kategóriu.
2. Pridaj otázku, vyber typ a obtiažnosť, vyplň štyri možnosti, označ správnu a pridaj nápovedu aj vysvetlenie. Náhľad je orientačný. Hra kontroluje rozmery vlastným písmom a používa najviac dva riadky na odpoveď.
3. Po úpravách klikni na **Exportovať JSON**. Uloženie vo formulári mení iba otvorenú sadu v pamäti prehliadača.
4. Pre vlastnú distribúciu polož súbor s presným názvom `questions.json` vedľa EXE alebo vedľa rozbalenej aplikácie .app na Macu. Pri posielaní zachovaj oba súbory spolu. Bez vlastného súboru hra používa pribalené vybrané slová.
5. Na výmenu sady v hre použi **Import / export JSON**. Pred potvrdením skontroluj počet otázok. Import nahradí celú sadu. Skryté a prázdne kategórie sa v nastaveniach neponúkajú. Tutoriál zostáva pevný.

Import sa ukladá do `user://word_database.json`. Pri distribúcii s vlastným súborom je import oddelený podľa odtlačku SHA-256 daného súboru. Ručný import má pri ďalšom spustení prednosť v rámci rovnakej sady. Pôvodný súbor zostáva zachovaný. Pri ďalšom importe vznikne záloha .bak. Ak načítanie zlyhá, hra skúsi zálohu a následne predvolenú sadu.

### Formát JSON

Editor aj hra čítajú aj starý slovník a verziu 1. Exportujú verziu 2. Limit je 5 MB, 100 kategórií a spolu 10 000 otázok. Každá otázka má jedinečné ID v rámci celej sady. Typ `fill_blank` vyžaduje práve jednu medzeru označenú znakom `_`. Pri `multiple_choice` sa znak `_` nepoužíva. Správna odpoveď musí zodpovedať jednej zo štyroch rôznych textových možností.

```json
{
  "version": 2,
  "categories": [{
    "id": "math", "name": "Násobilka", "enabled": true,
    "questions": [{
      "id": "m1", "type": "multiple_choice", "difficulty": "easy",
      "question": "Koľko je 7 × 8?", "options": ["48", "54", "56", "64"],
      "answer": "56", "hint": "Zdvojnásob 7 × 4.", "explanation": "28 + 28 = 56."
    }]
  }]
}
```

### Exporty a kontrola

V priečinku `project/game` použi exporty Godotu 4.8 s názvami `Windows Desktop` a `macOS`. Pre macOS exportuj do ZIP, aby zostali zachované oprávnenia. Aplikácia nemá notarizáciu Apple. Pred distribúciou ju otestuj na Macu.

Test `tools/test_word_database.gd` zapisuje do testovacieho profilu. Spúšťaj ho výhradne s novým izolovaným adresárom APPDATA. V PowerShelli s dostupným príkazom godot môžeš použiť tento postup.

```powershell
$original = $env:APPDATA
try {
    $env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))).FullName
    godot --headless --script res://tools/test_word_database.gd -- "test-root=$env:APPDATA" (Resolve-Path ../editor/matematika.json).Path
} finally {
    $env:APPDATA = $original
}
```
