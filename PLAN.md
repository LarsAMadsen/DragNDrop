# Plan: Kalender som Business Central Control Add-in

## Mål

Byg en kalender i Business Central med en JavaScript-baseret kontrol. Kalenderen skal kunne styles via et pakket stylesheet, modtage kalenderdata og indstillinger fra AL som JSON og sende brugerhandlinger tilbage til Business Central. AL er autoritativ for data og validering.

## Beslutninger for første version

- Kalenderens X-akse er ugedage; Y-aksen er uger i kalendergitteret.
- Alle opgaver i kalenderen skal have en prioritet. Prioriteten skal kunne vises og redigeres sammen med opgaven.
- Hver opgave skal have en obligatorisk indstilling for, om den må overlappe med andre opgaver (`allowOverlap`).
- Kalenderen skal vise tilgængelighedsintervaller, der angiver hvornår det er muligt at oprette opgaver.
- Opgaver og tilgængelighed understøtter gentagelser fra første version; gentagne opgaver skal kunne redigeres enkeltvis eller som serie.
- Opgaver understøtter heldagsdatoer såvel som start-/sluttid. Tidszone og gentagelsesundtagelser modelleres eksplicit.
- Første version understøtter periode-navigation, valg af dato/post samt oprettelse, redigering og sletning af kalenderposter.
- Første version har uge-, måned- og dagsvisning.
- AL udfører persistens og validering; JavaScript håndterer visning og brugerinteraktion.
- En BC-opsætningsside gør akse- og udseendeindstillinger konfigurerbare. Styling vælges gennem sikre temaindstillinger; brugere kan ikke indtaste vilkårlig CSS.
- Adgang styres via Business Central permission sets for læsning, oprettelse, redigering og sletning. En særskilt, skrivebeskyttet audit-historik gemmer ændringer og sletninger.
- Kalenderdata gemmes i nye, brugerdefinerede AL-tabeller: en kalendertabel som overordnet post, en opgavetabel og en tabel til tilgængelighedsintervaller. Opgaver og tilgængelighed knyttes til en kalender; standardtabeller bruges ikke som primær datakilde.
- CSS distribueres som et versionsstyret stylesheet. Dynamiske temaindstillinger mappes til godkendte CSS-klasser eller variabler; vilkårlig CSS fra JSON injiceres ikke.

## Implementeringsplan

1. **AL-skelet og indlæsningsside**
   - Opret nye AL-tabeller til kalendere, kalenderopgaver, tilgængelighedsintervaller og audit-historik. Kalendertabellen er overordnet post; opgaver og tilgængelighedsintervaller refererer til den via kalender-ID. Gem kalenderens akse- og temaindstillinger på kalenderposten eller i en tilknyttet indstillingstabel. Tilføj relaterede enums/tabeller efter behov.
   - Opret en kalenderliste, en opsætningsside, en skrivebeskyttet historikside og en dedikeret kalenderside med `usercontrol` og en `controladdin`; brugeren vælger kalenderen fra listen.
   - Definér permission sets for læse-, oprette-, redigere- og sletteadgang til kalendere, opgaver og tilgængelighedsintervaller samt læseadgang til audit-historikken.
   - Brug namespace `DefaultPublisher.DragNDrop`, når AL-objekterne oprettes.
   - Reservér nye AL-object IDs via projektets object-ID-administration inden oprettelse; brug ledige ID'er inden for appens deklarerede område 50100–50149.
   - Der er ingen demo-side i projektmappen nu; genopret den ikke som del af kalenderarbejdet, medmindre det ønskes særskilt.

2. **Web-assets og rendering**
   - Pak browser-native JavaScript og CSS sammen med control add-in’et via `Scripts` og `StyleSheets`.
   - Implementér responsive uge-, måned- og dagsvisninger samt navigation mellem perioder.
   - Vis tilgængelige tidsintervaller tydeligt i kalenderen, og gør tidsrum uden for tilgængeligheden utilgængelige for oprettelse.
   - Lad det pakkede stylesheet styre layout og tema. Opsætningssidens validerede temaindstillinger mappes til CSS-variabler og klasser; understøt ikke vilkårlig bruger-CSS.

3. **JSON-kontrakt og akser**
   - Definér et versionsmærket JSON-snapshot med synlig periode, locale, kalenderposter, gentagelsesdata, tilgængelighed samt `xAxis`-, `yAxis`- og temaindstillinger fra opsætningen for den valgte kalender.
   - Medtag en obligatorisk prioritet på hver opgave. Definér tilladte prioritetsværdier i AL, og repræsenter dem konsekvent i JSON.
   - Medtag også det obligatoriske booleske felt `allowOverlap` på hver opgave, så klienten kan vise indstillingen og sende ændringer tilbage.
   - Medtag et separat `availability`-sæt fra tilgængelighedstabellen med dato/tidsinterval, tidszone, gentagelsesregel og undtagelser/status, så JavaScript kan tegne de tidsrum, hvor opgaver må oprettes.
   - Medtag på opgaver dato eller start/slut, tidszone samt gentagelsesregel og undtagelser. Definér i JSON, om en ændring gælder én forekomst eller hele serien.
   - X-aksen beskriver ugedagskolonner, og Y-aksen beskriver ugerækker. Indstillinger kan styre synlighed, etiketter, rækkefølge og formateringsvalg.
   - Hold payloads afgrænsede og valider versionsnummer, felter, størrelser og tilladte handlinger.

4. **AL/JavaScript-kommunikation**
   - Når `ControlAddInReady` kaldes, sender AL det initiale JSON-snapshot til JavaScript via en procedure på control add-in’et.
   - JavaScript sender navigation, valg og CRUD-intentioner tilbage via `Microsoft.Dynamics.NAV.InvokeExtensibilityMethod`.
   - AL parser callbacks med `JsonObject`/`JsonToken`, validerer dem og sender et nyt snapshot efter gyldige operationer. AL afviser opgaver uden en gyldig prioritet eller `allowOverlap`-værdi og sender tilgængelighedsintervaller til klienten.

5. **Datatilpasning og CRUD**
   - Definér et afgrænset AL-interface mellem kalenderens UI/JSON-lag og datalaget.
   - Implementér opret, redigér og slet med AL-validering, rettighedskontrol og relevante forretningsregler. Kræv gyldig prioritet og `allowOverlap` ved oprettelse, og tillad ændring af begge felter ved redigering.
   - Skriv en audit-post ved oprettelse, ændring og sletning af kalender, opgave og tilgængelighedsinterval. Registrér kalender-/post-ID, handling, tidspunkt, bruger og før-/efterværdier; audit-poster er skrivebeskyttede og gemmes atomisk sammen med den tilhørende ændring.
   - Kontrollér opgaveintervaller i AL ved oprettelse og ændring. Overlap er kun tilladt, hvis begge opgaver har `allowOverlap = true`; fastlæg intervalgrænser og tidszonehåndtering i datamodellen.
   - Kontrollér også, at hele opgavens tidsinterval ligger inden for tilgængeligheden. JavaScript-visningen er kun vejledende; AL håndhæver reglen ved oprettelse og ændring.
   - Beregn gentagne forekomster og undtagelser konsekvent i AL med eksplicit tidszonehåndtering; gentagelsesforekomster må ikke omgå tilgængeligheds- eller overlapvalidering.
   - Brug de nye AL-tabeller som kalenderens datakilde. Alle opslag og ændringer af opgaver og tilgængelighed afgrænses til den valgte kalender; JavaScript må ikke være bundet direkte til tabelfelter.

6. **Validering og udrulning**
   - Byg og publicér mod det konfigurerede BC-miljø.
   - Test add-in readiness, navigation og uge-/måned-/dagsvisning; CRUD; indlæsning og lagring af kalenderens akse-/temaindstillinger; tilgængelige og utilgængelige intervaller; heldags- og tidsbestemte opgaver; gentagelser, enkeltforekomst-/serieændring og undtagelser; prioritet, `allowOverlap` og overlapsscenarier; adgangsrettigheder; korrekte audit-poster for oprettelse/ændring/sletning, uforanderlig historik og rollback ved fejl; responsivt stylesheet; samt ugyldige/for store JSON-callbacks.
   - Tilføj AL-tests for payload-, prioritets-, gentagelses-, overlap- og tilgængelighedsvalidering, audit-logning og databehandler, hvor reglerne kan isoleres.

## Afhængigheder

- AL-skelet og JSON-kontrakt skal være på plads, før integrationen af broen kan verificeres.
- Kalenderens JavaScript og CSS kan udvikles parallelt med kontraktarbejdet.
- CRUD og tilgængelighedsvalidering afhænger af, at relationerne mellem kalender, opgaver og tilgængelighed samt tidszone-/gentagelsesregler er defineret.
- Kalenderliste, opsætningsside og permission sets skal være på plads, før brugeradgang og kalenderkonfiguration kan afprøves.
- Endelig integrationstest kræver adgang til målmiljøet.

## Nuværende projektgrundlag

- `app.json` angiver Business Central application 29.0.0.0 og runtime 18.0 samt object range 50100–50149.
- AL-kildefilerne ligger under `src/`, herunder kalenderens tabeller, sider, codeunits, permission sets og profile.
- Install-codeunits ligger samlet i `src/install/`.
- Control add-in’et og dets browser-assets ligger samlet under `src/dradndropaddin/`: AL-objektet i mappen, JavaScript i `js/` og stylesheet i `css/`. `Scripts`- og `StyleSheets`-stierne peger på de nye placeringer.
- `.gitignore` udelader genererede AL-pakker og caches, kompilerede `.app`-filer, build-output og almindelige midlertidige/editorfiler.
- `.vscode/launch.json` peger på et OnPrem-miljø (`http://bc292`, instance `BC`) med konfigurationen `BC 29.2 (bc292)`. `Docker/CreateDocker.ps1` henter derimod aktuelt Sandbox-artifacts for version 29.2 og landekode `dk`; afklar målmiljøet før publicering.
- Kalender, control add-in og JavaScript/CSS-assets findes nu i projektet. JSON-kontrakten og øvrige funktioner skal stadig verificeres mod implementeringsplanen.

## Uden for første version

- Genoprettelse eller ændring af den tidligere demo-side; kalenderen åbnes fra den nye kalenderliste.
- Vilkårlig CSS, som sendes eller eksekveres fra JSON; styling begrænses til validerede temaindstillinger og det pakkede stylesheet.
- Eksternt kalenderbibliotek eller frontend-framework; første version bygges i browser-native JavaScript uden ekstra bibliotek.
