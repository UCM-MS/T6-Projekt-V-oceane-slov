# Zmeny: výprava za pokladom a minimapa (Veľká mapa)

Tlačidlo „Vstúpiť do vody“ spúšťa výpravu na generovanej mape. Pôvodná statická mapa bola odstránená.

## Čo pribudlo v hre

**Výprava za pokladom (viackrokový encounter)**
1. Na mape sa objaví potopený vrak (pulzuje a na minimape je hnedá značka).
2. Pri vraku sa otvorí úloha „Kapitánov denník“: 3 vety, treba aspoň 2 správne.
3. Po splnení sa ukáže truhla v jaskyni alebo na otvorenom morskom dne a na minimape sa objaví zlatá značka.
4. Pri truhle sa otvorí úloha „Zámok truhly“: 3 vety, všetky musia byť správne.
5. Po otvorení truhly sa zobrazí výsledok s perlou, 5 bonusovými bodmi a prehľadom ponoru. Hráč môže začať nový ponor alebo sa vrátiť do hlavného menu.
- Po prvom neúspechu hráč môže hneď stlačiť **Skúsiť znova**. Po druhom sa vrak aj truhla objavia na nových miestach a výprava pokračuje od vraku.
- Otázky sa berú zo slovníka podľa nastavení (spoluhlásky). V jednej úlohe sa slovo neopakuje. Chybné slová sa precvičujú ako pri zvieratkách.
- Vľavo hore je riadok s aktuálnym cieľom výpravy.

**Minimapa** (vpravo dole)
- Výrez dna vrátane jaskýň a hladiny sleduje žraloka a pri okrajoch zostáva v hraniciach mapy.
- Keď je vrak alebo truhla vo výreze, značka ukazuje ich polohu. Keď je aktuálny cieľ mimo výrezu, šípka na okraji ukazuje smer k nemu.

**Preddefinované miesta spawnu v dlaždiciach**
- Dlaždice v `map_tiles/` majú `Marker2D` body v skupinách:
  - `spawn_wreck`: rovné dno pre vrak (basin, spodok útesu a strmého svahu),
  - `spawn_chest`: miesta v jaskyniach (tunel, odbočka tunela, slepý koniec),
  - `spawn_chest_alt`: miesta mimo jaskýň (napríklad na útese, šelfe alebo svahu).
- Každý z troch prechodov medzi hĺbkami má miesto pre vrak aj truhlu. Generátor zozbiera miesta zo všetkých položených dlaždíc vrátane zrkadlovo otočených a pri presune vynechá predchádzajúce polohy.
- Nové miesto pridáš tak, že do dlaždice v editore vložíš `Marker2D` a dáš ho do jednej z týchto skupín.

## Súbory

Nové:
- `treasure_quest.gd`: logika výpravy (stavy, texty úloh, odmena)
- `quest_site.gd`: spoločný skript vraku a truhly (pulzovanie, otvorenie, zrkadlenie)
- `wreck.tscn`: vrak (kresba prevzatá z `dive_regions.tscn`)
- `chest.tscn`: truhla (zatvorená aj otvorená)
- `minimap.gd`: výrez mapy a značky cieľov

Upravené:
- `water.gd`: kvíz vie položiť viac otázok za sebou ako jednu úlohu, počítanie bonusových bodov a perál
- `large_map.gd`: zber miest spawnu z dlaždíc a výber miesta pre vrak a truhlu
- `large_dive.gd`, `large_dive.tscn`: spustenie výpravy, nastavenie minimapy, riadok s cieľom
- `dive.tscn`: minimapa v HUD s orezaním terénu na výrez
- `map_tiles/*.tscn`: pridané body spawnu

## Testovanie
V Godote 4.7.2 bol overený druhý pokus pri oboch úlohách, presun po dvoch neúspechoch a získanie odmeny. Kontrola 256 vygenerovaných máp overila počet a prístupnosť miest aj výber nových polôh pre oba objekty.

## Na dohodnutie
- Je výprava jedna na mapu, alebo sa má po otvorení truhly spustiť ďalšia?
- Akú odmenu chceme (perla a body sú zatiaľ provizórne)?
- Obťažnosť úloh: počet viet a koľko musí byť správne je v `treasure_quest.gd` v `CHALLENGES`.

---

# Zmeny: kreslená grafika dna

Dno, skaly, jaskyne a rastliny vo Veľkej mape sú teraz kreslené farbičkami na papieri, v rovnakom štýle ako zvieratká, len farebne. Čiary sú zámerne trochu roztrasené a farba nesedí presne v obrysoch.

## Ako to funguje
- **Textúry** v `sprites/terrain/`: piesok, zem, hlboká zem, skala, jaskyňa, neutrálna farbička (dá sa zafarbiť farbou uzla) a dve textúry ťahu (ceruzka a farbička). Sú bezšvové a nakreslené v dvojnásobnom rozlíšení.
- **`sketch_style.gd`**: spoločné nastavenia a pomocné funkcie (roztrasený obrys v dvoch ťahoch, vrstvy zeme pod pieskom).
- **`sketch_polygon.gd`** (na `Polygon2D`): výplň farbičkou + ceruzkový obrys. V inšpektore sa nastavuje `fill` (druh výplne), `outline` (celý obrys / bez obrysu / len povrch), `outline_strength` a `strata` (vrstvy zeme pre hlavné dno). Farba uzla výplň tónuje (biela = pôvodné farby textúry).
- **`sketch_line.gd`** (na `Line2D`): stonky a riasy ťahom farbičky s tenkým ceruzkovým okrajom.
- **`sketch_outline.gd`**: obrys iného polygónu nakreslený na inom mieste v strome (keď obrys prekrývajú iné kresby). Zatiaľ ho žiadna scéna nepoužíva.
- Všetky tri skripty sú `@tool`, takže kreslený vzhľad je vidieť aj v editore. Pomocné čiary sa do scény neukladajú.

## Upravené
- `large_map.gd`, `large_dive.tscn`: dno a jaskyne sa kreslia uzlami `Ground` (výplne) a `Outlines` (obrysy nad dlaždicami). Hladina ostala v `_draw()`. Kresba má vlastný generátor náhody zo seedu mapy, takže neovplyvňuje výber miest pre výpravu.
- `map_tiles/*.tscn`: dekorácie majú nové skripty a farebnejšie farby; dátové čiary `Floor`, `Ceiling`, `Crown`, `BranchFloor` sú skryté (obrys dna kreslí mapa). Kolízie a body spawnu sú bez zmeny.
- `dive.tscn`: hrebene v pozadí majú jemnú textúru farbičky (prejaví sa aj v tutoriáli).

## Poznámky
- Textúry sa dajú pregenerovať skriptom `tools/make_textures.py` (Python, mimo hry; priečinok má `.gdignore`).
- Vrak a truhla zatiaľ ostali v pôvodnom plochom štýle.
