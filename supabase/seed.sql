-- Dati iniziali (equivalenti ai dati demo precedentemente in memoria)
-- Nota: dopo aver creato un utente curatore in Authentication -> Users,
-- aggiungilo a public.curators con:
--   insert into public.curators (user_id, email, display_name)
--   values ('<UUID-UTENTE-AUTH>', 'curatore@museo.it', 'Curatore');

insert into public.artworks (id, title, artist, year, room, catalog, image_url, approved)
values
  (
    '11111111-1111-1111-1111-111111111101',
    'Canestra di frutta',
    'Caravaggio',
    '1599 ca.',
    'Sala 1',
    'Olio su tela, 31x47 cm. Una delle prime nature morte autonome della pittura italiana. La frutta mostra segni di avvizzimento: un richiamo alla fragilità della vita.',
    'assets/artworks/canestra.jpg',
    true
  ),
  (
    '11111111-1111-1111-1111-111111111102',
    'Ritratto di giovane donna',
    'Bottega veneta',
    '1530 ca.',
    'Sala 2',
    'Olio su tavola, 62x48 cm. Donazione Rossi, 1921. Restauro del 2018 ha rimosso una vernice ingiallita rivelando i colori originali della veste.',
    'assets/artworks/ritratto.jpg',
    true
  ),
  (
    '11111111-1111-1111-1111-111111111103',
    'Vaso a figure nere',
    'Pittore di Amasis',
    '540 a.C.',
    'Sala 3',
    'Ceramica attica, h 34 cm. Scena di banchetto con Dioniso. Rinvenuto in una tomba etrusca.',
    'assets/artworks/vaso.jpg',
    false
  ),
  (
    '11111111-1111-1111-1111-111111111104',
    'Paesaggio con rovine',
    'Scuola romana',
    '1680 ca.',
    'Sala 4',
    'Olio su tela, 98x134 cm. Veduta ideale con resti di un tempio. Inventario 1790.',
    'assets/artworks/paesaggio.jpg',
    false
  )
on conflict (id) do nothing;

insert into public.cards (artwork_id, lang, content)
values
  (
    '11111111-1111-1111-1111-111111111101',
    'it',
    'Una semplice canestra di frutta diventa un soggetto a sé. Osserva le foglie secche e i frutti avvizziti: Caravaggio non li abbellisce, e ci ricorda che tutto passa.'
  ),
  (
    '11111111-1111-1111-1111-111111111101',
    'en',
    'A simple basket of fruit becomes a subject in its own right. Look at the dried leaves and withered fruit: Caravaggio does not beautify them, reminding us that all things pass.'
  ),
  (
    '11111111-1111-1111-1111-111111111101',
    'fr',
    'Une simple corbeille de fruits devient un sujet à part entière. Regardez les feuilles sèches et les fruits flétris : Caravage ne les embellit pas, et nous rappelle que tout passe.'
  ),
  (
    '11111111-1111-1111-1111-111111111102',
    'it',
    'Lo sguardo diretto e la veste rossa dominano il ritratto. Dopo il restauro del 2018 i colori originali sono tornati visibili.'
  )
on conflict (artwork_id, lang) do nothing;
