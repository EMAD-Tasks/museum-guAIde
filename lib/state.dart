import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const langs = {'it': 'italiano', 'en': 'English', 'fr': 'français'};

class Artwork {
  Artwork({
    required this.id,
    required this.title,
    required this.artist,
    required this.year,
    required this.room,
    required this.catalog,
    Map<String, String>? cards,
    this.approved = false,
  }) : cards = cards ?? {};
  final String id, title, artist, year, room;
  String catalog; // fonte unica di verità
  final Map<String, String> cards; // lingua -> scheda generata
  bool approved;
}

class Question {
  Question(this.work, this.text, this.lang) : at = DateTime.now();
  final String work, text, lang;
  final DateTime at;
}

/// Chiamata LLM. Avvio: flutter run --dart-define=GROQ_API_KEY=...
/// Senza chiave restituisce '' e l'app usa la modalità demo.
/// In produzione sposta la chiamata in una Supabase Edge Function.
class Ai {
  static const _key = String.fromEnvironment('GROQ_API_KEY');
  static Future<String> complete(String system, String user) async {
    if (_key.isEmpty) return '';
    try {
      final r = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Authorization': 'Bearer $_key', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'temperature': 0.3,
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
        }),
      );
      return jsonDecode(utf8.decode(r.bodyBytes))['choices'][0]['message']['content'] as String;
    } catch (_) {
      return '';
    }
  }
}

class AppState extends ChangeNotifier {
  String lang = 'it';
  final questions = <Question>[];
  final works = <Artwork>[
    Artwork(
      id: '1', title: 'Canestra di frutta', artist: 'Caravaggio', year: '1599 ca.', room: 'Sala 1',
      catalog: 'Olio su tela, 31x47 cm. Una delle prime nature morte autonome della pittura italiana. '
          'La frutta mostra segni di avvizzimento: un richiamo alla fragilità della vita.',
      cards: {
        'it': 'Una semplice canestra di frutta diventa un soggetto a sé. Osserva le foglie secche e i frutti '
            'avvizziti: Caravaggio non li abbellisce, e ci ricorda che tutto passa.',
        'en': 'A simple basket of fruit becomes a subject in its own right. Look at the dried leaves and '
            'withered fruit: Caravaggio does not beautify them, reminding us that all things pass.',
        'fr': 'Une simple corbeille de fruits devient un sujet à part entière. Regardez les feuilles sèches '
            'et les fruits flétris : Caravage ne les embellit pas, et nous rappelle que tout passe.',
      },
      approved: true,
    ),
    Artwork(
      id: '2', title: 'Ritratto di giovane donna', artist: 'Bottega veneta', year: '1530 ca.', room: 'Sala 2',
      catalog: 'Olio su tavola, 62x48 cm. Donazione Rossi, 1921. Restauro del 2018 ha rimosso una vernice '
          'ingiallita rivelando i colori originali della veste.',
      cards: {'it': 'Lo sguardo diretto e la veste rossa dominano il ritratto. Dopo il restauro del 2018 '
          'i colori originali sono tornati visibili.'},
      approved: true,
    ),
    Artwork(
      id: '3', title: 'Vaso a figure nere', artist: 'Pittore di Amasis', year: '540 a.C.', room: 'Sala 3',
      catalog: 'Ceramica attica, h 34 cm. Scena di banchetto con Dioniso. Rinvenuto in una tomba etrusca.',
    ),
    Artwork(
      id: '4', title: 'Paesaggio con rovine', artist: 'Scuola romana', year: '1680 ca.', room: 'Sala 4',
      catalog: 'Olio su tela, 98x134 cm. Veduta ideale con resti di un tempio. Inventario 1790.',
    ),
  ];

  List<Artwork> get published => works.where((w) => w.approved).toList();
  int get approvedCount => published.length;

  String cardFor(Artwork w) => w.cards[lang] ?? w.cards['it'] ?? '';

  void setLang(String l) {
    lang = l;
    notifyListeners();
  }

  void approve(Artwork w) {
    w.approved = true;
    notifyListeners();
  }

  /// Il curatore aggiorna il catalogo: la scheda va rigenerata e rivista.
  void updateCatalog(Artwork w, String text) {
    w.catalog = text;
    w.approved = false;
    notifyListeners();
  }

  Future<void> generate(Artwork w) async {
    for (final e in langs.entries) {
      final out = await Ai.complete(
        'Scrivi la scheda di un\'opera per i visitatori di un museo: 2-3 frasi, tono coinvolgente, '
        'usa solo i dati del catalogo. Rispondi in ${e.value}.',
        '${w.title}, ${w.artist}, ${w.year}.\n${w.catalog}',
      );
      w.cards[e.key] = out.isNotEmpty ? out : '${w.title} - ${w.artist}, ${w.year}. ${w.catalog}';
    }
    w.approved = false;
    notifyListeners();
  }

  Future<String> ask(Artwork w, String q) async {
    questions.insert(0, Question(w.title, q, lang));
    notifyListeners();
    final out = await Ai.complete(
      'Sei l\'assistente di un museo. Rispondi solo con le informazioni del catalogo; se mancano, '
      'dillo con onestà. Massimo 4 frasi. Rispondi in ${langs[lang]}.',
      'Catalogo: ${w.title}, ${w.artist}, ${w.year}. ${w.catalog}\n\nDomanda: $q',
    );
    return out.isNotEmpty
        ? out
        : 'Modalità demo (nessuna chiave LLM). Dal catalogo: ${w.catalog}';
  }
}

final app = AppState();
