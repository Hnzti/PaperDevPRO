# PaperDev 2.1 (build 17) – ruční checklist pro iPhone a iPad

Každý bod má číslo, ať se dá chyba nahlásit jako „4.6 neprošlo“. U každého bodu je za šipkou očekávaný výsledek.
Sloupec **Kde** říká, kde bod projít: **obě** = iPhone i iPad, **iPhone**, **iPad**.

Před začátkem:

- Nainstalovat Debug build z Xcode na obě zařízení.
- Jazyk aplikace nechat česky (texty níže jsou české), jazykům je věnovaná část 11.
- Na iPhonu mít vypnutý tichý režim a hlasitost aspoň na půl, jinak zvuky nepůjdou slyšet.
- Části 1–9 projít celé na iPhonu. Na iPadu stačí části 1, 2, 3, 10 a 12 a namátkou zbytek.
- Kvůli času používat krátké časy: v Přípravě v sekci **Proces** nastavit fáze ručně na 10–20 s.

---

## 1. První spuštění a prázdná obrazovka

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 1.1 | obě | Smazat aplikaci, nainstalovat znovu, spustit | ☐ Černá obrazovka s červeným textem, žádný bílý záblesk při startu |
| 1.2 | obě | Prohlédnout prázdnou obrazovku | ☐ Nahoře pole **+**, tři řádky nápovědy (klepni na +, podrž +, podrž pole), název PaperDev a upozornění o safelightu |
| 1.3 | obě | Prohlédnout tlačítka dole | ☐ Vlevo **SETUP**, vpravo **START** zašedlý a nereaguje |
| 1.4 | obě | Zkontrolovat stavový řádek | ☐ Hodiny, baterie a signál nejsou vidět |
| 1.5 | obě | Aplikace se na nic neptá | ☐ Žádná žádost o oprávnění ani o notifikace |

## 2. Časovač – jeden papír

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 2.1 | obě | Klepnout na **+** | ☐ Přibude pole **Papír 1** se stavem PŘIPRAVENO a silným rámečkem, objeví se řada fází a velký čas první fáze |
| 2.2 | obě | Prohlédnout řadu fází | ☐ Fáze jsou číslované (1. Vývojka, 2. Přendání, …), každá má čas ve tvaru `mm:ss min`, aktuální má silný rámeček |
| 2.3 | obě | **START** | ☐ Stav BĚŽÍ, čas odpočítává po sekundě, pravé tlačítko je **PAUSE**, levé **SETUP** zašedne a nereaguje |
| 2.4 | obě | Nechat doběhnout posledních 5 s fáze | ☐ Každou z posledních 5 sekund pípne a zavibruje |
| 2.5 | obě | Přechod do další fáze | ☐ Jiný zvuk a vibrace, nadpis a čas se změní, řada fází se posune na aktuální |
| 2.6 | obě | **PAUSE** | ☐ Stav POZASTAVENO, čas stojí, tlačítka **RESET** a **RESUME** |
| 2.7 | obě | Počkat 20 s, pak **RESUME** | ☐ Pokračuje přesně od času, kde stál |
| 2.8 | obě | **PAUSE**, pak **RESET** | ☐ Papír se vrátí na první fázi, stav PŘIPRAVENO |
| 2.9 | obě | Nechat celý proces doběhnout | ☐ Závěrečný zvuk, stav DOKONČENO, v poli papíru HOTOVO, **START** zašedlý, **SETUP** aktivní |
| 2.10 | obě | Porovnat se stopkami v jiném telefonu | ☐ Fáze 2 min se od stopek neliší o víc než 1 s |

## 3. Víc papírů a zkoušky

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 3.1 | obě | Podržet **+** asi půl sekundy | ☐ Přibude **Zkouška 1**; krátké klepnutí přitom zkoušku nepřidá |
| 3.2 | obě | Prohlédnout fáze zkoušky | ☐ Končí ustalovačem, bez praní, tónování, pomocné lázně, stabilizátoru i smáčedla |
| 3.3 | obě | Přidat Papír 1, Papír 2, Zkoušku 1, Zkoušku 2 | ☐ Číslování papírů a zkoušek je oddělené, nejnovější pole je vlevo hned za **+** |
| 3.4 | obě | Spustit tři pole krátce po sobě | ☐ Všechna odpočítávají zároveň, v každém poli běží vlastní čas |
| 3.5 | obě | Přepínat mezi běžícími poli | ☐ Velký čas, fáze a tlačítka vždy patří vybranému poli |
| 3.6 | obě | Jedno pole pozastavit, ostatní nechat běžet | ☐ Pozastavené stojí, ostatní běží dál |
| 3.7 | obě | Sledovat zvuky při více běžících polích | ☐ Pípá jen vybrané pole; nevybrané doběhne potichu (ověřit, že to tak chcete) |
| 3.8 | obě | Podržet pole papíru | ☐ Okno „Opravdu? Tímto smažete proces.“ s **BUDIŽ** a **NIKOLIVĚK** |
| 3.9 | obě | **NIKOLIVĚK**, pak znovu a klepnout mimo okno | ☐ V obou případech se nic nesmaže |
| 3.10 | obě | **BUDIŽ** na běžícím vybraném poli | ☐ Pole zmizí, vybere se jiné, ostatní běží dál |
| 3.11 | obě | Smazat všechna pole | ☐ Vrátí se prázdná obrazovka s nápovědou |
| 3.12 | iPhone | Přidat 8 a víc polí | ☐ Řada se dá posouvat do strany, nic se nedeformuje |

## 4. Na pozadí, zamknutí, restart

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 4.1 | obě | Spustit papír, odejít na plochu na 30 s, vrátit se | ☐ Čas odpovídá skutečně uplynulé době |
| 4.2 | obě | Spustit papír, zamknout na dobu delší než jedna fáze | ☐ Po odemknutí je ve správné pozdější fázi se správným zbytkem času |
| 4.3 | obě | Spustit papír, zamknout na dobu delší než celý proces | ☐ Po návratu DOKONČENO, zazní jeden závěrečný zvuk (ne série) |
| 4.4 | obě | Po 4.3 otevřít Přípravu | ☐ **Použito** u vývojky, přerušovače i ustalovače stouplo přesně o 1 |
| 4.5 | obě | Spustit papír, vyhodit aplikaci z přepínače, po 30 s spustit | ☐ Papír je zpátky a čas je dopočítaný |
| 4.6 | obě | Jedno pole běží, druhé pozastavené, třetí hotové; vyhodit aplikaci a spustit | ☐ Všechna tři jsou zpět ve správném stavu, čísla polí sedí, vybrané zůstalo vybrané |
| 4.7 | obě | Vyhodit aplikaci, nechat papír doběhnout „bez ní“, spustit | ☐ DOKONČENO a **Použito** je započtené jen jednou, i po dalším restartu |
| 4.8 | obě | Během běhu přijmout hovor nebo stáhnout Ovládací centrum | ☐ Čas se neztratí, po návratu sedí |
| 4.9 | obě | Nechat aplikaci s hotovými poli přes noc (nad 12 h) | ☐ Pole jsou pryč, nastavení Přípravy zůstalo |
| 4.10 | obě | Po dobu běhu na pozadí | ☐ Nepřijde žádná notifikace a displej se sám nerozsvítí |

## 5. Příprava – papír a rozměry

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 5.1 | obě | **SETUP** | ☐ Obrazovka Příprava, šipka zpět vlevo, ozubené kolo vpravo |
| 5.2 | obě | Vrátit se šipkou, pak znovu a vrátit se tahem od levého okraje | ☐ Oba způsoby fungují |
| 5.3 | obě | Otevřít **Typ papíru** | ☐ List zdola, černý s červeným textem, filtr značek Foma / Ilford / Kentmere |
| 5.4 | obě | Projít všechny tři značky | ☐ Foma 9 papírů, Ilford 9, Kentmere 1; u každého je vidět RC nebo FB |
| 5.5 | obě | Z výchozího nastavení (papír i vývojka Foma) vybrat Ilford MULTIGRADE RC Deluxe | ☐ Papír zkoušky se změní na stejný, vývojka se přepne na ilfordskou s pečetí |
| 5.5b | obě | Mít ručně zvolenou vývojku cizí značky (bez pečeti) a změnit papír | ☐ Vývojka zůstane, jak jste ji zvolili |
| 5.6 | obě | Otevřít **Rozměr** | ☐ Nabídka odpovídá papíru (RC Deluxe má 18 rozměrů) |
| 5.6b | obě | Otevřít **Rozměr** u papíru Foma (např. Fomabrom Variant) | ☐ 11 rozměrů od 9 x 13 po 50 x 60 cm, mezi nimi 20,3 x 25,4, 27,9 x 35,6 a 30,5 x 40,6 cm; Retrobrom jich má 9 |
| 5.7 | obě | Zvolit **Vlastní**, nastavit 13 × 18 cm, **BUDIŽ** | ☐ Rozměr se zobrazí v řádku; kolečka jdou po celých cm od 1 do 100 |
| 5.8 | obě | S vlastním rozměrem změnit papír | ☐ Vlastní rozměr zůstane |
| 5.9 | obě | Se standardním rozměrem přejít na papír, který ho nemá | ☐ Nastaví se první rozměr nového papíru |
| 5.10 | obě | V sekci **Papír zkouška** zvolit jiný papír a rozměr než hlavní | ☐ Nová zkouška na časovači používá tento papír, nový papír ten hlavní |
| 5.11 | obě | Zapnout praní u zkoušky, přidat zkoušku | ☐ Zkouška má navíc fázi Praní |

## 6. Příprava – vývojka, přerušovač, ustalovač

Projít stejně pro všechny tři lázně.

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 6.1 | obě | Otevřít **Chemie** | ☐ Filtr značek, výběr přepíše řádek; ředění se nastaví na platné pro daný papír |
| 6.2 | obě | Změnit **Ředění** | ☐ Změní se čas a řádky Chemikálie / Voda |
| 6.3 | obě | **Objem** nastavit na 1 l při ředění 1+9 | ☐ Chemikálie 100 ml, Voda 900 ml |
| 6.4 | obě | Objem stáhnout na minimum | ☐ Nejde pod 10 ml; kolečka jdou do 20 l a po 10 ml |
| 6.5 | obě | Změnit **Teplotu** | ☐ Čas se přepočítá; u času z datasheetu je pečeť, u přepočteného trojúhelník |
| 6.6 | obě | Zvolit vývojku jiné značky než papír | ☐ V seznamu má trojúhelník (vývojka značky papíru pečeť); dá se vybrat, čas má trojúhelník místo pečeti |
| 6.6b | obě | S papírem Ilford otevřít seznam vývojek | ☐ Značka Foma ve filtru není: její vývojky mají časy jen pro papíry Foma a objeví se až s nimi |
| 6.7 | obě | Dole na stránce | ☐ Legenda vysvětluje pečeť (přesný čas) a trojúhelník (přepočtený čas nebo vývojka jiné značky než papír) |
| 6.8 | obě | Namátkou 5 kombinací papír + vývojka + ředění + teplota porovnat s datasheetem | ☐ Časy sedí s datasheetem |
| 6.9 | obě | Změnit čas přendání u vývojky se zapnutým **SYNC** | ☐ Změní se i ostatní přendání se zapnutým SYNC |
| 6.10 | obě | Vypnout SYNC u ustalovače, změnit jeho přendání | ☐ Změní se jen ono; změna jiného přendání ho nepřepíše |
| 6.11 | obě | Znovu zapnout SYNC u ustalovače | ☐ Převezme hodnotu ostatních |
| 6.12 | obě | Vypnout SYNC, nastavit různá přendání, odejít na časovač a vrátit se do Přípravy | ☐ **Ověřit:** SYNC je zase zapnutý u všech a první změna přepíše i ručně odlišené časy. Rozhodnout, jestli je to chtěné |

## 7. Spotřeba chemie a vydatnost

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 7.1 | obě | Dokončit jeden papír, otevřít Přípravu | ☐ **Použito** 1x u vývojky, přerušovače, ustalovače; **Vydatnost** klesla pod 100 % (u chemie bez udané vydatnosti je `--`) |
| 7.2 | obě | Dokončit zkoušku (malý rozměr) | ☐ Použito stoupne o 1, vydatnost klesne méně než u velkého papíru |
| 7.3 | obě | Papír pozastavit a resetovat před koncem | ☐ Použito se nezmění |
| 7.4 | obě | Dokončit několik papírů 30 × 40 v 500 ml vývojky | ☐ Vydatnost klesá postupně k 0 %, nejde do záporu a nic nespadne |
| 7.5 | obě | Zvýšit objem z 1 l na 2 l | ☐ Použito zůstane, vydatnost stoupne (dolití čerstvé lázně) |
| 7.6 | obě | Snížit objem z 2 l na 1 l | ☐ Procento vydatnosti zůstane stejné (odlití) |
| 7.7 | obě | Točit kolečky objemu přes mezihodnoty a list zavřít | ☐ Vydatnost se přepočítá až po zavření listu, ne během točení |
| 7.8 | obě | **RESET** u Použito se zapnutým SYNC | ☐ Vynuluje vývojku, přerušovač i ustalovač se zapnutým SYNC |
| 7.9 | obě | Vypnout SYNC u přerušovače, RESET u něj | ☐ Vynuluje jen přerušovač |
| 7.10 | obě | Změnit ředění, pak vrátit původní | ☐ Každé ředění má vlastní počítadlo, původní hodnota je zpět |
| 7.11 | obě | Vyhodit aplikaci a spustit | ☐ Použito i vydatnost zůstaly |
| 7.12 | obě | SYNC u Použito v sekcích Tónování, Stabilizace, Pomocná lázeň, Smáčedlo | ☐ **Ověřit:** zaškrtávátko se přepíná, ale RESET vždy nuluje jen vlastní lázeň. Rozhodnout, jestli tam SYNC má být |

## 8. Volitelné lázně a sekce Proces

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 8.1 | obě | Vybrat RC papír | ☐ Sekce **Pomocná lázeň na praní** není vidět |
| 8.2 | obě | Vybrat FB papír a zapnout pomocnou lázeň | ☐ Sekce se rozbalí, **Čas praní** se zkrátí (nebo zůstane), nikdy neprodlouží |
| 8.3 | obě | Ilford WASHAID na ilfordském FB papíře | ☐ Před lázní je první praní, závěrečné praní je kratší |
| 8.4 | obě | Na časovači s pomocnou lázní | ☐ Pořadí: Ustalovač → (Oplach) → Pomocná lázeň → Praní |
| 8.5 | obě | Zapnout **Tónování**, HARMAN Selenium 1+20 | ☐ Má čas z datasheetu; na časovači Tónování a po něm Praní po tónování |
| 8.6 | obě | Selenium 1+3, **Ruční pokračování** zapnuté | ☐ V Procesu „Opticky“; na časovači se u tónování zastaví s `--:--` a čeká |
| 8.7 | obě | V 8.6 klepnout **RESUME** | ☐ Pokračuje do další fáze a běží dál |
| 8.8 | obě | Selenium 1+3, Ruční pokračování vypnuté | ☐ Tónování odpočítává 3 minuty |
| 8.9 | obě | Fomatoner Sepia | ☐ Řádky Bělení (lázeň A), Praní po bělení, Tónování (lázeň B) a poznámka o míchání lázní zvlášť |
| 8.10 | obě | Časovač se Sepií | ☐ Pořadí: … Praní → Bělení → Praní po bělení → Tónování → Praní po tónování |
| 8.11 | obě | Zapnout **Stabilizaci** | ☐ Je poslední fází po závěrečném praní; poznámka „Potom už neprat“ |
| 8.12 | obě | Se zapnutou stabilizací zapnout **Smáčedlo** a naopak | ☐ Nikdy nejsou zapnuté obě najednou |
| 8.13 | obě | Smáčedlo ILFOTOL bez vlastního času | ☐ Čas „Pár sekund“; na časovači čeká na klepnutí |
| 8.14 | obě | V Procesu nastavit smáčedlu 30 s | ☐ Na časovači odpočítává 30 s; po vrácení na 0 zase čeká |
| 8.15 | obě | Vše zapnuté najednou (pomocná lázeň, tónování, stabilizace) | ☐ Pořadí fází dává smysl, přendání jsou mezi všemi lázněmi |
| 8.16 | obě | V **Procesu** změnit čas vývojky ručně | ☐ Nový čas je v Procesu i na časovači |
| 8.17 | obě | Po 8.16 změnit teplotu vývojky | ☐ Ruční čas vývojky se zahodí, ostatní ruční časy zůstanou |
| 8.18 | obě | Nastavit několik ručních časů, změnit papír | ☐ Všechny ruční časy se zahodí |
| 8.19 | obě | Nastavit fázi na 0 min 0 s a na 999 min | ☐ Nic nespadne, časovač hodnotu zobrazí rozumně |

## 9. Úprava papírů, presety, resety

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 9.1 | obě | Mít dva připravené papíry, u vybraného změnit v Přípravě rozměr | ☐ Změní se jen vybraný, druhý má pořád své nastavení |
| 9.2 | obě | Vybrat starší papír a otevřít Přípravu | ☐ Příprava ukazuje nastavení, se kterým byl udělán |
| 9.3 | obě | Vybrat zkoušku a otevřít Přípravu | ☐ Vidět je celé nastavení včetně praní a tónování, ne zkrácená varianta |
| 9.4 | obě | Otevřít Přípravu u dokončeného papíru | ☐ Nahoře upozornění, že změny přepíšou časy i spotřebu |
| 9.5 | obě | U dokončeného papíru změnit rozměr | ☐ Papír zůstane DOKONČENO, Použito se nezvýší, vydatnost se přepočítá |
| 9.6 | obě | U dokončeného papíru změnit vývojku | ☐ Spotřeba se přesune ze staré vývojky na novou (stará −1, nová +1) |
| 9.7 | obě | **Předvolba** bez uložených presetů | ☐ Řádek ukazuje „Žádný uložený“; list má sloty A–Z, každý „Prázdný“ s **ULOŽIT** |
| 9.8 | obě | Uložit do A, C a Z | ☐ Slot ukazuje název papíru a tlačítka **PŘEPSAT** a **SMAZAT**; řádek ukazuje „3 uložené“ |
| 9.9 | obě | Uložit 1 a pak 5 presetů | ☐ Skloňování: „1 uložená“, „5 uložených“ |
| 9.10 | obě | Změnit nastavení, pak klepnout na uložený slot | ☐ Načte se celé uložené nastavení včetně ručních časů, objemů a teplot |
| 9.11 | obě | **PŘEPSAT** | ☐ Potvrzení „Tímto přepíšete Předvolba A“; BUDIŽ přepíše, NIKOLIVĚK ne |
| 9.12 | obě | **SMAZAT** | ☐ Potvrzení; po BUDIŽ je slot zase Prázdný |
| 9.13 | obě | Vyhodit aplikaci a spustit | ☐ Presety zůstaly |
| 9.14 | obě | **RESET PŘÍPRAVY** → BUDIŽ | ☐ Nastavení je výchozí, pole na časovači zůstala, presety i spotřeba zůstaly |
| 9.15 | obě | **RESET PROJEKTU** → BUDIŽ | ☐ Návrat na časovač, žádná pole, číslování znovu od 1, presety i spotřeba zůstaly |
| 9.16 | obě | U obou resetů zvolit NIKOLIVĚK | ☐ Nic se nezmění |

## 10. Nastavení

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 10.1 | obě | Vypnout **Zvuky** | ☐ Časovač nepípá, vibrace zůstávají |
| 10.2 | iPhone | Vypnout **Haptiku** | ☐ Nevibruje, zvuky zůstávají |
| 10.3 | iPhone | Zapnout tichý režim telefonu | ☐ Zvuky nehrají, vibrace ano |
| 10.4 | obě | Pustit hudbu v jiné aplikaci a spustit časovač | ☐ Hudba se zastaví (ověřit, že to tak chcete) |
| 10.5 | obě | **Neusínat** zapnuté, nechat aplikaci 5 min ležet | ☐ Displej nezhasne |
| 10.6 | obě | **Neusínat** vypnuté | ☐ Displej zhasne podle nastavení systému; čas po odemknutí sedí |
| 10.7 | obě | Zapnout **Nízký jas**, posuvník 5 % až 60 % | ☐ Jas se mění hned, krok po 5 % |
| 10.8 | obě | Odejít z aplikace s vypnutým „Ponechat jas“ | ☐ Jas systému se vrátí na původní hodnotu |
| 10.9 | obě | Totéž se zapnutým „Ponechat jas“ | ☐ Jas zůstane nízký i mimo aplikaci |
| 10.10 | obě | Vypnout Nízký jas | ☐ Jas se vrátí na původní hodnotu |
| 10.11 | obě | S nízkým jasem vyhodit aplikaci z přepínače | ☐ **Ověřit:** jas se vrátí, nezůstane trvale ztlumený |
| 10.12 | obě | **Výchozí přendání** + a − | ☐ Rozsah 0–120 s; nová hodnota platí po RESETU PŘÍPRAVY |
| 10.13 | obě | **Jednotky teploty** přepnout na °F | ☐ Teploty v Přípravě jsou v celých °F, časy se nezměnily |
| 10.14 | obě | **Jednotky míry** na Imperiální | ☐ Rozměry v palcích, vlastní rozměr po celých palcích 1–40 |
| 10.15 | obě | Vrátit metrické | ☐ Hodnoty se vrátí beze změny (žádné 12,99 cm) |
| 10.16 | obě | Verze | ☐ 2.1 |
| 10.17 | obě | **Zásady soukromí** a **Podpora** | ☐ Otevřou se, text je celý, zpět funguje šipkou i tahem |
| 10.18 | obě | Copyright | ☐ Letošní rok |
| 10.19 | obě | Vyhodit aplikaci a spustit | ☐ Všechna nastavení zůstala |

## 11. Jazyky

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 11.1 | obě | Otevřít **Jazyk** | ☐ 17 jazyků, aktuální je zvýrazněný |
| 11.2 | obě | Přepnout na angličtinu | ☐ Všechno se přeloží hned, bez restartu |
| 11.3 | iPhone | V každém ze 17 jazyků projít prázdný časovač, časovač s papírem, Přípravu, presety, Nastavení | ☐ Nic nepřetéká, není oříznuté ani se nepřekrývá; žádný text nezůstal v cizím jazyce |
| 11.4 | obě | Tlačítka časovače v každém jazyce | ☐ START / PAUSE / RESUME / RESET / SETUP zůstávají anglicky |
| 11.5 | obě | Z češtiny zvolit ruštinu | ☐ Okno s jednou ruskou větou a potvrzením; po potvrzení je aplikace rusky |
| 11.6 | obě | Z ukrajinštiny zvolit ruštinu | ☐ Stejné okno jako v 11.5 |
| 11.7 | obě | Z angličtiny zvolit ruštinu | ☐ Přepne rovnou bez okna |
| 11.8 | obě | Japonština, čínština, řečtina | ☐ Znaky se vykreslují, nejsou tam čtverečky |
| 11.9 | obě | Smazat aplikaci, v systému nastavit němčinu, nainstalovat | ☐ Aplikace začne německy |
| 11.10 | obě | Totéž se systémovým jazykem, který aplikace neumí (třeba polština) | ☐ Aplikace začne anglicky |

## 12. iPad, rozložení, přístupnost, tma

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 12.1 | iPhone | Otočit telefon na šířku | ☐ Aplikace zůstane na výšku |
| 12.2 | iPad | Všechny čtyři orientace na časovači, v Přípravě a v Nastavení | ☐ Rozložení se přizpůsobí, velký čas není oříznutý |
| 12.3 | iPad | Otočit během běžícího časovače a s otevřeným listem výběru | ☐ Čas běží dál, list zůstane použitelný |
| 12.4 | iPad | Split View a Slide Over v nejužší šířce | ☐ Vše je čitelné a dosažitelné |
| 12.5 | iPad | Přesunout aplikaci do Split View během běhu | ☐ Čas se neztratí |
| 12.6 | obě | Systémové písmo na největší velikost (Zpřístupnění) | ☐ Texty se neořezávají, tlačítka jsou dosažitelná |
| 12.7 | iPhone | Nejmenší podporovaný telefon (SE), pokud je k dispozici | ☐ Tlačítka START a SETUP se vejdou, čas je čitelný |
| 12.8 | obě | VoiceOver na časovači | ☐ Čte fázi a zbývající čas, tlačítka mají názvy, u **+** zazní nápověda o podržení |
| 12.9 | obě | VoiceOver v Přípravě u času | ☐ Čte „přesně dle dokumentace“ nebo „přepočet nebo interpolace bez záruky“ |
| 12.10 | obě | Ve tmě projít všechny obrazovky, listy, kolečka a potvrzovací okna | ☐ Nikde bílá ani světle šedá plocha, žádný bílý záblesk při přechodech |
| 12.11 | obě | Ve tmě otevřít přepínač aplikací a vrátit se | ☐ Náhled aplikace je černý |
| 12.12 | obě | Zapnout v systému světlý režim | ☐ Aplikace zůstává černá s červeným textem |

## 13. Aktualizace ze starší verze

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 13.1 | iPhone | Nainstalovat verzi z App Storu, uložit presety, dokončit pár papírů, změnit nastavení | ☐ Data jsou připravená |
| 13.2 | iPhone | Přes ni nainstalovat build 17 z Xcode (bez smazání) | ☐ Aplikace se spustí bez pádu |
| 13.3 | iPhone | Zkontrolovat presety | ☐ Presety A–Z zůstaly a jdou načíst |
| 13.4 | iPhone | Zkontrolovat spotřebu | ☐ Použito a vydatnost odpovídají stavu před aktualizací |
| 13.5 | iPhone | Zkontrolovat nastavení | ☐ Jazyk, jednotky, zvuky a jas zůstaly |
| 13.6 | iPhone | Načíst starý preset s chemií, jejíž časy se mezitím opravily | ☐ Preset ukazuje nové, opravené časy |

## 14. Před odesláním

| # | Kde | Krok | Očekávaný výsledek |
|---|---|---|---|
| 14.1 | obě | Nainstalovat Release build (TestFlight) a projít části 2, 4 a 9 | ☐ Chová se stejně jako Debug |
| 14.2 | obě | Projít kroky „HOW TO TEST“ z `AppReviewNotes.txt` přesně podle textu | ☐ Všechny čtyři kroky jdou projít tak, jak jsou popsané |
| 14.3 | obě | Zařízení s iOS 17.0, pokud je k dispozici | ☐ Aplikace se spustí a časovač funguje |
| 14.4 | obě | Hodinu běžného používání s několika papíry | ☐ Žádný pád, zaseknutí ani zpomalení; telefon se nepřehřívá |

---

## Nalezené chyby

| Bod | Zařízení a iOS | Co se stalo | Co se čekalo |
|---|---|---|---|
| | | | |
