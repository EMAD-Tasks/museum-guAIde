# OutOfTheLoop - MVP

Requisiti: Flutter 3.19+.

    flutter create . --platforms=android,ios   # genera le cartelle native
    flutter pub get
    flutter run                                 # modalità demo (senza LLM)
    flutter run --dart-define=GROQ_API_KEY=xxx  # con assistente reale (Groq)

## Cosa c'è
- Visitatore: elenco opere approvate, scheda in IT/EN/FR, chat con l'assistente (risponde solo dal catalogo).
- Curatore: modifica catalogo, genera/rigenera schede, approva; metriche e registro domande.

## Prossimi passi
1. Supabase: tabelle artworks, cards(lang), questions; auth curatore; sostituire i dati in lib/state.dart.
2. Spostare la chiamata Groq in una Edge Function (la chiave non deve stare nell'app).
3. Apertura da QR code sui cartellini (deep link /opera/:id).
