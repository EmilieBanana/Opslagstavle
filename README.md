# Opslagstavle – sådan får I appen online

Appen består af tre dele, som I selv ejer:

| Del | Hvad den gør | Pris |
|---|---|---|
| **Filerne i denne mappe** | Selve appen (design og funktioner) | Gratis |
| **Supabase** | Database, login, billeder og live-opdatering mellem jeres telefoner | Gratis plan |
| **GitHub Pages** | Gør appen tilgængelig på et fast link | Gratis |

Det tager cirka 30–45 minutter første gang. Gør det helst på en computer. En iPad kan også bruges, men det er lettere med mus og tastatur.

> **Godt at vide om gratisplanen:** Supabase sætter et gratis projekt på pause, hvis det slet ikke bliver brugt i en uge. I får en mail inden, og projektet kan startes igen med ét klik i Supabase. Bruger I appen jævnligt, sker det ikke.

---

## Trin 1 · Opret databasen i Supabase

1. Gå til **supabase.com** og tryk på **Start your project**. Opret en konto, fx med din e-mail eller din GitHub-konto.
2. Tryk på **New project**.
   - **Name:** fx `opslagstavle`
   - **Database password:** Tryk på *Generate a password*, og gem koden et sikkert sted. Appen bruger den ikke, men I kan få brug for den senere.
   - **Region:** Vælg en europæisk region, fx *Central EU (Frankfurt)* eller *North EU (Stockholm)*.
   - Tryk på **Create new project**, og vent et par minutter, til projektet er klar.
3. Åbn **SQL Editor** i menuen til venstre, og tryk på **New query**.
4. Åbn filen **`supabase/schema.sql`** fra denne mappe, markér hele indholdet og kopiér det. Sæt det ind i SQL Editor, og tryk på **Run**.
   - Der skal stå *Success* nederst. Står der en advarsel om, at forespørgslen er "destructive", trykker du bare på **Run** igen.

## Trin 2 · Indstil login

1. Gå til **Authentication** i menuen til venstre.
2. Find indstillingerne for **E-mail** (typisk under *Sign In / Providers* → *Email*).
   - Sørg for, at **Enable email signups / Allow new users to sign up** er slået **til**.
   - Slå **Confirm email** **fra**. Så kan Martin og andre, I inviterer, komme i gang med det samme uden at vente på en bekræftelsesmail. Ingen kan se jeres data uden en invitationskode fra jer, så det er sikkert.
   - Tryk på **Save**.

## Trin 3 · Find jeres to nøgler

1. Gå til **Project Settings** (tandhjulet) → **API Keys** (eller **Data API** / **API**).
2. Kopiér **Project URL**. Den ligner `https://abcdefghijk.supabase.co`.
3. Kopiér jeres **Publishable key**. Den starter med `sb_publishable_…`. Hvis I kun kan se ældre nøgler, bruger I nøglen, der hedder **anon public**.
   - Brug **aldrig** nøglen, der hedder *secret* eller *service_role*. Den må ikke ligge i appen.

Begge værdier skal bruges i trin 5. Gem dem i en note imens.

## Trin 4 · Læg appen på GitHub

1. Gå til **github.com**, og opret en gratis konto. Brugernavnet bliver en del af jeres link, fx `sara-og-martin`.
2. Tryk på **+** øverst til højre → **New repository**.
   - **Repository name:** `opslagstavle`
   - Vælg **Public**. Det er nødvendigt for den gratis hosting. Koden indeholder ingen af jeres data eller adgangskoder.
   - Tryk på **Create repository**.
3. Tryk på linket **uploading an existing file**.
4. Træk **alle filerne** fra denne mappe ind i vinduet: `index.html`, `config.js`, `manifest.webmanifest`, `icon-192.png`, `icon-512.png`, `apple-touch-icon.png`, `README.md` og mappen `supabase`.
5. Tryk på **Commit changes**.

## Trin 5 · Sæt jeres nøgler ind

1. Åbn filen **`config.js`** inde på GitHub, og tryk på blyanten (**Edit**).
2. Sæt jeres værdier ind mellem de enkelte anførselstegn:
   ```js
   supabaseUrl: 'https://abcdefghijk.supabase.co',
   supabaseKey: 'sb_publishable_xxxxxxxxxxxx'
   ```
3. Tryk på **Commit changes** (to gange).

## Trin 6 · Slå hjemmesiden til

1. Gå til **Settings** → **Pages** i jeres repository.
2. Under **Build and deployment** vælger du **Source: Deploy from a branch** og derefter **Branch: main** og **/ (root)**. Tryk på **Save**.
3. Vent 1–2 minutter, og genindlæs siden. Øverst står nu jeres link, fx
   **`https://sara-og-martin.github.io/opslagstavle/`**

Gå tilbage til Supabase → **Authentication** → **URL Configuration**, og sæt **Site URL** til jeres link. Så virker links i mails om ny adgangskode.

## Trin 7 · Kom i gang

1. Åbn jeres link, og tryk på **Opret en konto**.
2. Som den første får du tilbudt at **oprette jeres tavle**. Vælg et navn til husstanden, og tryk på **Opret tavlen**.
3. Åbn **menuen** (☰) → **Inviter et medlem**. Tryk på **Kopiér invitation**, og send beskeden til Martin.
4. Martin åbner linket, opretter sin konto og skriver koden. Så ser I den samme tavle, og ændringer vises live hos jer begge.

### Læg appen på hjemmeskærmen (iPhone og iPad)

Åbn linket i **Safari** → tryk på **Del** (firkanten med pilen) → **Føj til hjemmeskærm** → **Tilføj**. Gør det på hver enhed.

---

## Invitationer

Appen har to slags invitationskoder. Begge laves i menuen og kan bruges én gang i 30 dage.

- **Inviter et medlem:** Personen får adgang til jeres tavle.
- **Giv en anden sin egen tavle:** Personen, fx din mor, får sin helt egen tavle. Hun kan ikke se jeres, og I kan ikke se hendes i appen. Hun kan selv invitere sine egne medlemmer.

En bruger kan være med i flere husstande. Er man det, kan man skifte tavle i menuen.

> Den, der ejer Supabase-kontoen, kan teknisk set se alle data i Supabases administrationspanel. Det er godt at nævne for dem, I giver en egen tavle.

## Sikkerhedskopi

Gå til menuen → **Hent sikkerhedskopi**. Så gemmes jeres tavle som en fil. Gør det fx et par gange om året.

## Ændringer senere

Al koden ligger i `index.html`. Vil I have ændringer, så upload en ny `index.html` til GitHub (**Add file** → **Upload files**). Siden opdateres efter et minut eller to. Jeres data ligger i Supabase og bliver ikke påvirket.

## Hvis noget driller

| Problem | Løsning |
|---|---|
| Appen siger *"kunne ikke starte"* | Tjek, at `config.js` har jeres Project URL og publishable key, uden ekstra mellemrum. |
| *"Forkert e-mail eller adgangskode"* | Brug **Glemt adgangskode?** på login-siden. Husk Site URL fra trin 6. |
| *"Du skal først bekræfte din e-mail"* | Slå **Confirm email** fra (trin 2), eller tryk på linket i mailen. |
| Ændringer vises ikke hos den anden | Luk og åbn appen. Den henter altid det nyeste, når den åbnes. |
| Projektet er sat på pause | Log ind på supabase.com, og tryk på **Restore project**. |
