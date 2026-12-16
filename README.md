# OutOfTheLoop - MVP

Requisiti: Flutter 3.19+ (testato con Flutter 3.50 / Dart 3.14).

    flutter pub get
    flutter run                                  # modalità demo locale
    flutter run \
      --dart-define=SUPABASE_URL=https://xxx.supabase.co \
      --dart-define=SUPABASE_ANON_KEY=xxx        # con backend Supabase + Edge Function

## Cosa c'è
- **Visitatore**: accesso diretto all'elenco opere approvate con immagini, scheda multilingue (IT/EN/FR) e chat con l'assistente basata sul catalogo.
- **Curatore (accesso separato)**: login dedicato tramite icona discreta nell'header (`Area curatori`) protetto da Supabase Auth + tabella `public.curators`; gestione opere, caricamento immagini (`artwork-images`), generazione/approvazione schede e registro domande.
- **Backend Supabase**:
  - Schema e policy RLS in `supabase/migrations/0001_init.sql` (`curators`, `artworks`, `cards`, `questions` + bucket `artwork-images`).
  - Dati iniziali in `supabase/seed.sql`.
  - Edge Function `supabase/functions/ai-assistant/index.ts` che custodisce `GROQ_API_KEY` lato server (`supabase secrets set GROQ_API_KEY=...`).

## Configurazione rapida Supabase
1. Applica `supabase/migrations/0001_init.sql` (e opzionalmente `supabase/seed.sql`).
2. Crea un utente in **Authentication → Users** e registralo in `public.curators`:
   `insert into public.curators (user_id, email, display_name) values ('<UUID>', 'curatore@museo.it', 'Curatore');`
3. Imposta il segreto Groq e distribuisci la Edge Function:
   `supabase secrets set GROQ_API_KEY=gsk_...`
   `supabase functions deploy ai-assistant`

## Resta fuori
- Apertura da QR code sui cartellini (deep link `/opera/:id`).
