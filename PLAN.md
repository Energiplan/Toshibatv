# Plan: tv:ns startsida

Allt körs från paddan. Home Assistant Green är datorn. Inget av detta är testat på din tv.

## A. Bygg appen (en gång)
1. Skapa ett tomt repo på GitHub (klart: Energiplan/Toshibatv). Välj Public, så kan Home Assistant hämta appen utan inloggning. Repot innehåller inga lösenord, bara ortens ungefärliga koordinater och en signeringsnyckel för testbygget.
2. Säg till Claude. Claude lägger in filerna, startar bygget och rättar eventuella byggfel.

## B. Förbered
3. Tv:n: Om > tryck 7 gånger på Build > Utvecklaralternativ > USB-felsökning på. Finns ”Nätverksfelsökning” eller ”ADB-felsökning” slår du på den också. Kontrollera tv:ns IP under Nätverk (förvalt 192.168.1.22; annars kör `export TV_HOST=<ip>` först).
4. Home Assistant: installera tillägget (appen) "Terminal & SSH" och öppna det.
5. I terminalen:

       cd /share && git clone https://github.com/Energiplan/Toshibatv && cd Toshibatv
       bash tv.sh forbered

## C. Kolla och städa
6. `bash tv.sh kolla` (godkänn rutan på tv:n). Skicka listan till Claude, så kompletterar vi debloat.txt och kontrollerar paketnamnen i tema/config.json.
7. `bash tv.sh stada`

## D. Ny startsida
8. `APK_URL=https://github.com/Energiplan/Toshibatv/releases/latest/download/app-release.apk bash tv.sh installera`
9. Installera SVT Play, TV4 Play, SkyShowtime och Disney+ från Play Butik om de saknas.
10. `bash tv.sh tema`. Knappen **Övriga appar** ligger under de sex brickorna. Appar som ändå syns som egna brickor döljer vi med `hidden_apps` (de finns kvar under knappen).
11. Nyårsafton: `bash tv.sh nyar`. Tillbaka till öknen: `bash tv.sh tema`
12. Fota skärmen och skicka, så justerar vi placering och storlek.

## E. Avsluta
13. `bash tv.sh klart`

Om något går fel: `bash tv.sh angra` (kräver att felsökning är på).

## F. Senare: "Ta med" och schema
- Lägg `ha/tv.yaml` som en ny instrumentpanel i Home Assistant (adress `/lovelace/tv` eller den du väljer).
- Skapa hjälparna: text `input_text.ta_med_mandag` till `_fredag`, växel `input_boolean.lovlage`, kalender `calendar.familj`.
- Installera TV Bro på tv:n och lägg till en sjunde bricka "Ta med" som öppnar panelen. Ändra i `tema/config.json`:
  - `"columns": 7`, lägg `com.phlox.tvwebbrowser` sist i `dock_apps`
  - `"app_labels": ["com.phlox.tvwebbrowser=Ta med"]`
  - `"launch_actions": ["com.phlox.tvwebbrowser=view:http://<HA-IP>:8123/lovelace/tv"]`
- Därefter eventuellt: väder från Home Assistant, rörliga motiv, snö när det snöar.

Ingår inte här: elmätning (värmepump och förråd), det tar vi som eget projekt.
