# Guida al setup di Supabase e Groq

Questa guida spiega come collegare **OutOfTheLoop** a un database Supabase reale e al modello LLM su Groq tramite Edge Function, senza esporre la chiave Groq nell'app.

---

## 1. Crea il progetto su Supabase

1. Vai su [supabase.com](https://supabase.com) e crea un nuovo progetto.
2. In **Project Settings → API** annota:
   - **Project URL** (`SUPABASE_URL`)
   - **Publishable / anon key** (`SUPABASE_ANON_KEY`)

---

## 2. Crea tabelle, policy RLS e Storage

Puoi applicare lo schema in due modi:

### Opzione A: Da Dashboard Supabase (senza CLI)
1. Apri **SQL Editor** nella dashboard Supabase.
2. Copia e esegui tutto il contenuto di `supabase/migrations/0001_init.sql`.
3. *(Opzionale)* Per caricare le 4 opere di esempio, copia ed esegui anche `supabase/seed.sql`.

### Opzione B: Con Supabase CLI
```bash
supabase login
supabase link --project-ref <TUO_PROJECT_REF>
supabase db push
```
Se vuoi inserire anche i dati iniziali, esegui `supabase/seed.sql` dall'SQL Editor.

---

## 3. Crea l'utente curatore

1. Nella dashboard Supabase vai su **Authentication → Users** e clicca **Add user → Create new user**.
2. Inserisci email e password del curatore e copia l'**User UID** appena creato.
3. Apri **SQL Editor** e registra quell'utente nella tabella `public.curators`:
   ```sql
   insert into public.curators (user_id, email, display_name)
   values ('<USER_UID>', 'curatore@museo.it', 'Curatore');
   ```
   > Solo gli utenti presenti in `public.curators` possono modificare il catalogo, generare schede, approvare opere e leggere le domande dei visitatori.

---

## 4. Configura Groq e distribuisci la Edge Function

1. Crea una API key gratuita su [console.groq.com](https://console.groq.com/keys) (formato `gsk_...`).
2. Imposta la chiave come segreto lato server su Supabase (non va mai messa nel `.env` di Flutter):
   ```bash
   supabase secrets set GROQ_API_KEY=gsk_la_tua_chiave
   ```
   *(In alternativa puoi impostarla da Dashboard → **Edge Functions → Secrets**.)*
3. Distribuisci la Edge Function `ai-assistant`:
   ```bash
   supabase functions deploy ai-assistant
   ```
   La funzione usa di default `openai/gpt-oss-120b` su Groq (con fallback automatico sui modelli disponibili nel tuo account, oppure personalizzabile con il segreto `GROQ_MODEL`) sia per generare le schede multilingue (`mode: "generate"`) sia per rispondere ai visitatori (`mode: "ask"`).

---

## 5. Configura `.env` e avvia l'app

1. Nel progetto esiste già un file `.env` vuoto creato a partire da `.env.example`. Compilalo con i valori del punto 1:
   ```env
   SUPABASE_URL=https://tuoprogetto.supabase.co
   SUPABASE_ANON_KEY=la_tua_anon_key
   ```
   *(Il file `.env` è già ignorato in `.gitignore`.)*
2. Scarica le dipendenze e avvia l'app:
   ```bash
   flutter pub get
   flutter run
   ```

> Se `.env` viene lasciato vuoto, l'app continua a funzionare in modalità demo locale.
