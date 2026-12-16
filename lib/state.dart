import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const langs = {'it': 'italiano', 'en': 'English', 'fr': 'français'};

/// Configurazione Supabase da `.env` (o `--dart-define` come override).
const _defineSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _defineSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _defineSupabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

String _firstEnv(List<String> keys) {
  if (!dotenv.isInitialized) return '';
  for (final k in keys) {
    final v = (dotenv.maybeGet(k) ?? '').trim();
    if (v.isNotEmpty) return v;
  }
  return '';
}

String get supabaseUrl {
  if (_defineSupabaseUrl.isNotEmpty) return _defineSupabaseUrl;
  return _firstEnv([
    'SUPABASE_URL',
    'NEXT_PUBLIC_SUPABASE_URL',
    'VITE_SUPABASE_URL',
    'EXPO_PUBLIC_SUPABASE_URL',
  ]);
}

String get supabaseAnonKey {
  if (_defineSupabaseAnonKey.isNotEmpty) return _defineSupabaseAnonKey;
  if (_defineSupabasePublishableKey.isNotEmpty) {
    return _defineSupabasePublishableKey;
  }
  return _firstEnv([
    'SUPABASE_ANON_KEY',
    'SUPABASE_PUBLISHABLE_KEY',
    'SUPABASE_PUBLISHABLE_DEFAULT_KEY',
    'NEXT_PUBLIC_SUPABASE_ANON_KEY',
    'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_DEFAULT_KEY',
    'VITE_SUPABASE_ANON_KEY',
    'VITE_SUPABASE_PUBLISHABLE_DEFAULT_KEY',
    'EXPO_PUBLIC_SUPABASE_KEY',
  ]);
}

bool get isSupabaseConfigured =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

class Artwork {
  Artwork({
    required this.id,
    required this.title,
    required this.artist,
    required this.year,
    required this.room,
    required this.catalog,
    this.imageUrl,
    Map<String, String>? cards,
    this.approved = false,
  }) : cards = cards ?? {};

  final String id;
  String title;
  String artist;
  String year;
  String room;
  String catalog; // fonte unica di verità
  String? imageUrl; // URL remoto (Storage) o path asset locale
  final Map<String, String> cards; // lingua -> scheda generata
  bool approved;

  factory Artwork.fromMap(Map<String, dynamic> row) {
    final cardsList = (row['cards'] as List?) ?? const [];
    final cardsMap = <String, String>{};
    for (final item in cardsList) {
      if (item is Map<String, dynamic>) {
        final l = item['lang'] as String?;
        final c = item['content'] as String?;
        if (l != null && c != null) {
          cardsMap[l] = c;
        }
      }
    }
    return Artwork(
      id: row['id'] as String,
      title: (row['title'] as String?) ?? '',
      artist: (row['artist'] as String?) ?? '',
      year: (row['year'] as String?) ?? '',
      room: (row['room'] as String?) ?? '',
      catalog: (row['catalog'] as String?) ?? '',
      imageUrl: row['image_url'] as String?,
      cards: cardsMap,
      approved: (row['approved'] as bool?) ?? false,
    );
  }
}

class Question {
  Question({
    required this.work,
    required this.text,
    required this.lang,
    this.answer,
    DateTime? at,
  }) : at = at ?? DateTime.now();

  final String work;
  final String text;
  final String lang;
  final String? answer;
  final DateTime at;

  factory Question.fromMap(Map<String, dynamic> row) => Question(
        work: (row['artwork_title'] as String?) ?? '',
        text: (row['question_text'] as String?) ?? '',
        lang: (row['lang'] as String?) ?? 'it',
        answer: row['answer_text'] as String?,
        at: DateTime.tryParse((row['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}

class AppState extends ChangeNotifier {
  AppState();

  String lang = 'it';
  bool _initialized = false;
  bool loading = false;
  String? errorMessage;

  bool isCurator = false;
  String? curatorEmail;

  final questions = <Question>[];
  final works = <Artwork>[];
  final Map<String, Uint8List> _localImages = {};

  SupabaseClient? get _client =>
      isSupabaseConfigured && _initialized ? Supabase.instance.client : null;

  Uint8List? localImageFor(String artworkId) => _localImages[artworkId];

  List<Artwork> get published => works.where((w) => w.approved).toList();
  int get approvedCount => published.length;

  String cardFor(Artwork w) => w.cards[lang] ?? w.cards['it'] ?? '';

  String? _dotenvError;

  String get configStatusHint {
    if (isSupabaseConfigured) return 'Supabase configurato.';
    if (_dotenvError != null) return 'Errore lettura .env: $_dotenvError';
    if (!dotenv.isInitialized) return 'File .env non caricato nel bundle.';
    if (supabaseUrl.isEmpty && supabaseAnonKey.isEmpty) {
      return 'SUPABASE_URL e SUPABASE_ANON_KEY vuoti o non trovati in .env (riavvia l\'app dopo aver salvato .env).';
    }
    if (supabaseUrl.isEmpty) return 'SUPABASE_URL mancante in .env.';
    return 'Chiave pubblica Supabase (SUPABASE_ANON_KEY / SUPABASE_PUBLISHABLE_KEY) mancante in .env.';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    if (!dotenv.isInitialized) {
      try {
        await dotenv.load(fileName: '.env');
      } catch (e) {
        _dotenvError = e.toString();
      }
    }
    if (isSupabaseConfigured) {
      try {
        await Supabase.initialize(
          url: supabaseUrl,
          publishableKey: supabaseAnonKey,
        );
        _initialized = true;
        await _syncCuratorSession();
        await refreshAll();
      } catch (e) {
        _initialized = true;
        errorMessage = 'Errore inizializzazione Supabase: $e';
        _loadDemoSeed();
      }
    } else {
      _initialized = true;
      _loadDemoSeed();
    }
  }

  void _loadDemoSeed() {
    works
      ..clear()
      ..addAll([
        Artwork(
          id: '11111111-1111-1111-1111-111111111101',
          title: 'Canestra di frutta',
          artist: 'Caravaggio',
          year: '1599 ca.',
          room: 'Sala 1',
          imageUrl: 'assets/artworks/canestra.jpg',
          catalog:
              'Olio su tela, 31x47 cm. Una delle prime nature morte autonome della pittura italiana. '
              'La frutta mostra segni di avvizzimento: un richiamo alla fragilità della vita.',
          cards: {
            'it':
                'Una semplice canestra di frutta diventa un soggetto a sé. Osserva le foglie secche e i frutti '
                'avvizziti: Caravaggio non li abbellisce, e ci ricorda che tutto passa.',
            'en':
                'A simple basket of fruit becomes a subject in its own right. Look at the dried leaves and '
                'withered fruit: Caravaggio does not beautify them, reminding us that all things pass.',
            'fr':
                'Une simple corbeille de fruits devient un sujet à part entière. Regardez les feuilles sèches '
                'et les fruits flétris : Caravage ne les embellit pas, et nous rappelle que tout passe.',
          },
          approved: true,
        ),
        Artwork(
          id: '11111111-1111-1111-1111-111111111102',
          title: 'Ritratto di giovane donna',
          artist: 'Bottega veneta',
          year: '1530 ca.',
          room: 'Sala 2',
          imageUrl: 'assets/artworks/ritratto.jpg',
          catalog:
              'Olio su tavola, 62x48 cm. Donazione Rossi, 1921. Restauro del 2018 ha rimosso una vernice '
              'ingiallita rivelando i colori originali della veste.',
          cards: {
            'it':
                'Lo sguardo diretto e la veste rossa dominano il ritratto. Dopo il restauro del 2018 '
                'i colori originali sono tornati visibili.',
          },
          approved: true,
        ),
        Artwork(
          id: '11111111-1111-1111-1111-111111111103',
          title: 'Vaso a figure nere',
          artist: 'Pittore di Amasis',
          year: '540 a.C.',
          room: 'Sala 3',
          imageUrl: 'assets/artworks/vaso.jpg',
          catalog:
              'Ceramica attica, h 34 cm. Scena di banchetto con Dioniso. Rinvenuto in una tomba etrusca.',
        ),
        Artwork(
          id: '11111111-1111-1111-1111-111111111104',
          title: 'Paesaggio con rovine',
          artist: 'Scuola romana',
          year: '1680 ca.',
          room: 'Sala 4',
          imageUrl: 'assets/artworks/paesaggio.jpg',
          catalog:
              'Olio su tela, 98x134 cm. Veduta ideale con resti di un tempio. Inventario 1790.',
        ),
      ]);
    notifyListeners();
  }

  Future<void> _syncCuratorSession() async {
    final client = _client;
    if (client == null) return;
    final user = client.auth.currentUser;
    if (user == null) {
      isCurator = false;
      curatorEmail = null;
      return;
    }
    final row = await client
        .from('curators')
        .select('user_id, email')
        .eq('user_id', user.id)
        .maybeSingle();
    if (row == null) {
      await client.auth.signOut();
      isCurator = false;
      curatorEmail = null;
      return;
    }
    isCurator = true;
    curatorEmail = (row['email'] as String?) ?? user.email;
  }

  Future<void> refreshAll() async {
    final client = _client;
    if (client == null) return;
    loading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final rows = await client
          .from('artworks')
          .select(
              'id, title, artist, year, room, catalog, image_url, approved, cards(lang, content)')
          .order('created_at', ascending: true);

      works
        ..clear()
        ..addAll((rows as List)
            .map((e) => Artwork.fromMap(Map<String, dynamic>.from(e as Map))));

      if (isCurator) {
        await loadQuestions();
      } else {
        questions.clear();
      }
    } catch (e) {
      errorMessage = 'Errore nel caricamento da Supabase: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadQuestions() async {
    final client = _client;
    if (client == null || !isCurator) return;
    final rows = await client
        .from('questions')
        .select('artwork_title, question_text, answer_text, lang, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    questions
      ..clear()
      ..addAll((rows as List)
          .map((e) => Question.fromMap(Map<String, dynamic>.from(e as Map))));
    notifyListeners();
  }

  void setLang(String l) {
    lang = l;
    notifyListeners();
  }

  Future<String?> signInCurator(String email, String password) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return 'Inserisci email e password.';
    }
    final client = _client;
    if (client == null) {
      // Modalità demo locale senza Supabase configurato
      isCurator = true;
      curatorEmail = cleanEmail;
      notifyListeners();
      return null;
    }
    try {
      final res = await client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        return 'Autenticazione non riuscita.';
      }
      final curatorRow = await client
          .from('curators')
          .select('user_id, email')
          .eq('user_id', user.id)
          .maybeSingle();
      if (curatorRow == null) {
        await client.auth.signOut();
        return 'Questo account non è abilitato come curatore.';
      }
      isCurator = true;
      curatorEmail = (curatorRow['email'] as String?) ?? user.email;
      await refreshAll();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Errore di accesso: $e';
    }
  }

  Future<void> signOutCurator() async {
    final client = _client;
    if (client != null) {
      await client.auth.signOut();
    }
    isCurator = false;
    curatorEmail = null;
    if (client != null) {
      await refreshAll();
    } else {
      notifyListeners();
    }
  }

  Future<void> approve(Artwork w, {bool value = true}) async {
    final client = _client;
    if (client != null) {
      await client
          .from('artworks')
          .update({'approved': value}).eq('id', w.id);
    }
    w.approved = value;
    notifyListeners();
  }

  /// Il curatore aggiorna i dati o il catalogo: se cambia il catalogo la scheda va rivista.
  Future<void> updateArtwork(
    Artwork w, {
    String? title,
    String? artist,
    String? year,
    String? room,
    String? catalog,
    String? imageUrl,
    bool clearImage = false,
  }) async {
    final nextTitle = title ?? w.title;
    final nextArtist = artist ?? w.artist;
    final nextYear = year ?? w.year;
    final nextRoom = room ?? w.room;
    final nextCatalog = catalog ?? w.catalog;
    final nextImageUrl = clearImage ? null : (imageUrl ?? w.imageUrl);
    final catalogChanged = nextCatalog != w.catalog;
    final nextApproved = catalogChanged ? false : w.approved;

    final client = _client;
    if (client != null) {
      await client.from('artworks').update({
        'title': nextTitle,
        'artist': nextArtist,
        'year': nextYear,
        'room': nextRoom,
        'catalog': nextCatalog,
        'image_url': nextImageUrl,
        'approved': nextApproved,
      }).eq('id', w.id);
    }

    w.title = nextTitle;
    w.artist = nextArtist;
    w.year = nextYear;
    w.room = nextRoom;
    w.catalog = nextCatalog;
    w.imageUrl = nextImageUrl;
    w.approved = nextApproved;
    if (clearImage) {
      _localImages.remove(w.id);
    }
    notifyListeners();
  }

  Future<void> createArtwork({
    required String title,
    required String artist,
    required String year,
    required String room,
    required String catalog,
    String? imageUrl,
  }) async {
    final cleanImage =
        (imageUrl != null && imageUrl.trim().isNotEmpty) ? imageUrl.trim() : null;
    final client = _client;
    if (client != null) {
      final inserted = await client
          .from('artworks')
          .insert({
            'title': title.trim(),
            'artist': artist.trim(),
            'year': year.trim(),
            'room': room.trim(),
            'catalog': catalog.trim(),
            'image_url': cleanImage,
            'approved': false,
          })
          .select(
              'id, title, artist, year, room, catalog, image_url, approved')
          .single();
      works.add(Artwork.fromMap(Map<String, dynamic>.from(inserted)));
    } else {
      works.add(Artwork(
        id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
        title: title.trim(),
        artist: artist.trim(),
        year: year.trim(),
        room: room.trim(),
        catalog: catalog.trim(),
        imageUrl: cleanImage,
        approved: false,
      ));
    }
    notifyListeners();
  }

  Future<String?> uploadArtworkImage(
    Artwork w,
    Uint8List bytes,
    String extension,
  ) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    final safeExt = ext.isEmpty ? 'jpg' : ext;
    final client = _client;
    if (client == null) {
      _localImages[w.id] = bytes;
      notifyListeners();
      return null;
    }
    final path = '${w.id}/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    await client.storage.from('artwork-images').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: safeExt == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );
    final publicUrl =
        client.storage.from('artwork-images').getPublicUrl(path);
    await updateArtwork(w, imageUrl: publicUrl);
    return publicUrl;
  }

  /// Genera o rigenera le schede multilingue tramite Edge Function `ai-assistant`.
  Future<void> generate(Artwork w) async {
    final client = _client;
    if (client != null) {
      final res = await client.functions.invoke(
        'ai-assistant',
        body: {'mode': 'generate', 'artworkId': w.id},
      );
      final data = res.data;
      if (data is Map && data['cards'] is Map) {
        final map = Map<String, dynamic>.from(data['cards'] as Map);
        for (final e in map.entries) {
          w.cards[e.key] = e.value.toString();
        }
      }
      w.approved = false;
      notifyListeners();
      return;
    }

    // Fallback demo locale senza Supabase configurato
    for (final e in langs.entries) {
      w.cards[e.key] =
          '${w.title} (${w.artist}, ${w.year}). ${w.catalog}';
    }
    w.approved = false;
    notifyListeners();
  }

  /// Pone una domanda all'assistente tramite Edge Function `ai-assistant`.
  Future<String> ask(Artwork w, String q) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client.functions.invoke(
          'ai-assistant',
          body: {
            'mode': 'ask',
            'artworkId': w.id,
            'question': q,
            'lang': lang,
          },
        );
        final data = res.data;
        final answer = (data is Map ? data['answer'] : null)?.toString();
        if (answer != null && answer.isNotEmpty) {
          if (isCurator) {
            await loadQuestions();
          }
          return answer;
        }
      } catch (e) {
        return 'Errore nella chiamata all\'assistente: $e';
      }
    }

    // Fallback demo locale
    final answer =
        'Modalità demo (Supabase non configurato). Dal catalogo: ${w.catalog}';
    questions.insert(
      0,
      Question(work: w.title, text: q, lang: lang, answer: answer),
    );
    notifyListeners();
    return answer;
  }

  void resetForTest() {
    lang = 'it';
    isCurator = false;
    curatorEmail = null;
    loading = false;
    errorMessage = null;
    questions.clear();
    _localImages.clear();
    _initialized = true;
    _loadDemoSeed();
  }
}

final app = AppState();
