import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/artwork_image.dart';

class CuratorPage extends StatelessWidget {
  const CuratorPage({super.key});

  Future<void> _addArtwork(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final artistCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    final catalogCtrl = TextEditingController();
    final imageCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nuova opera'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Titolo'),
            ),
            TextField(
              controller: artistCtrl,
              decoration: const InputDecoration(labelText: 'Artista'),
            ),
            TextField(
              controller: yearCtrl,
              decoration: const InputDecoration(labelText: 'Anno'),
            ),
            TextField(
              controller: roomCtrl,
              decoration: const InputDecoration(labelText: 'Sala'),
            ),
            TextField(
              controller: imageCtrl,
              decoration: const InputDecoration(
                labelText: 'URL immagine (opzionale)',
              ),
            ),
            TextField(
              controller: catalogCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Dati di catalogo'),
            ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Crea'),
          ),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await app.createArtwork(
        title: titleCtrl.text,
        artist: artistCtrl.text.isEmpty ? 'Autore ignoto' : artistCtrl.text,
        year: yearCtrl.text.isEmpty ? 's.d.' : yearCtrl.text,
        room: roomCtrl.text.isEmpty ? 'Sala 1' : roomCtrl.text,
        catalog: catalogCtrl.text,
        imageUrl: imageCtrl.text,
      );
    }

    titleCtrl.dispose();
    artistCtrl.dispose();
    yearCtrl.dispose();
    roomCtrl.dispose();
    catalogCtrl.dispose();
    imageCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            backgroundColor: C.burgundy,
            foregroundColor: C.cream,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pannello curatore'),
                if (app.curatorEmail != null)
                  Text(
                    app.curatorEmail!,
                    style: const TextStyle(fontSize: 12, color: C.salmon),
                  ),
              ],
            ),
            actions: [
              if (isSupabaseConfigured)
                IconButton(
                  tooltip: 'Aggiorna da Supabase',
                  icon: const Icon(Icons.refresh),
                  onPressed: app.refreshAll,
                ),
              IconButton(
                tooltip: 'Esci dall\'area curatore',
                icon: const Icon(Icons.logout),
                onPressed: app.signOutCurator,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: C.burgundy,
            foregroundColor: C.cream,
            onPressed: () => _addArtwork(context),
            icon: const Icon(Icons.add),
            label: const Text('Nuova opera'),
          ),
          body: RefreshIndicator(
            onRefresh: app.refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Row(children: [
                  _Metric(
                    '${app.approvedCount}/${app.works.length}',
                    'Schede approvate',
                  ),
                  const SizedBox(width: 12),
                  _Metric(
                    '${app.questions.length}',
                    'Domande dei visitatori',
                  ),
                ]),
                const SizedBox(height: 16),
                Text('Opere', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                for (final w in app.works) _WorkTile(w),
                const SizedBox(height: 16),
                Text(
                  'Domande dei visitatori',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (app.questions.isEmpty)
                  const Text(
                    'Ancora nessuna domanda. Compariranno qui quando i visitatori usano l\'assistente.',
                  ),
                for (final q in app.questions)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(q.text),
                    subtitle: Text('${q.work} - ${q.lang.toUpperCase()}'),
                    leading: const Icon(Icons.help_outline, color: C.terracotta),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .55),
            border: const Border(top: BorderSide(color: C.gold, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );
}

class _WorkTile extends StatefulWidget {
  const _WorkTile(this.w);
  final Artwork w;

  @override
  State<_WorkTile> createState() => _WorkTileState();
}

class _WorkTileState extends State<_WorkTile> {
  bool _busy = false;
  bool _uploading = false;

  Future<void> _edit() async {
    final titleCtrl = TextEditingController(text: widget.w.title);
    final artistCtrl = TextEditingController(text: widget.w.artist);
    final yearCtrl = TextEditingController(text: widget.w.year);
    final roomCtrl = TextEditingController(text: widget.w.room);
    final imageCtrl = TextEditingController(text: widget.w.imageUrl ?? '');
    final catalogCtrl = TextEditingController(text: widget.w.catalog);

    final save = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifica opera e catalogo'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Titolo'),
            ),
            TextField(
              controller: artistCtrl,
              decoration: const InputDecoration(labelText: 'Artista'),
            ),
            TextField(
              controller: yearCtrl,
              decoration: const InputDecoration(labelText: 'Anno'),
            ),
            TextField(
              controller: roomCtrl,
              decoration: const InputDecoration(labelText: 'Sala'),
            ),
            TextField(
              controller: imageCtrl,
              decoration: const InputDecoration(
                labelText: 'URL o percorso immagine',
              ),
            ),
            TextField(
              controller: catalogCtrl,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Dati di catalogo'),
            ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    if (save == true) {
      final cleanImg = imageCtrl.text.trim();
      await app.updateArtwork(
        widget.w,
        title: titleCtrl.text.trim(),
        artist: artistCtrl.text.trim(),
        year: yearCtrl.text.trim(),
        room: roomCtrl.text.trim(),
        catalog: catalogCtrl.text.trim(),
        imageUrl: cleanImg.isEmpty ? null : cleanImg,
        clearImage: cleanImg.isEmpty,
      );
    }

    titleCtrl.dispose();
    artistCtrl.dispose();
    yearCtrl.dispose();
    roomCtrl.dispose();
    imageCtrl.dispose();
    catalogCtrl.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    if (_uploading) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() => _uploading = true);
      final bytes = await picked.readAsBytes();
      final parts = picked.name.split('.');
      final ext = parts.length > 1 ? parts.last : 'jpg';
      await app.uploadArtworkImage(widget.w, bytes, ext);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore caricamento immagine: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final hasCard = w.cards.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .55),
        border: Border.all(color: C.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArtworkImage(artwork: w, width: 64, height: 64, borderRadius: 6),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    '${w.artist}, ${w.year} - ${w.room}',
                    style: const TextStyle(fontSize: 12, color: C.terracotta),
                  ),
                ],
              ),
            ),
            Chip(
              label: Text(
                w.approved ? 'Approvata' : 'Da rivedere',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              backgroundColor: w.approved ? C.gold : C.terracotta,
              visualDensity: VisualDensity.compact,
              side: BorderSide.none,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          w.catalog,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13),
        ),
        if (hasCard) ...[
          const SizedBox(height: 8),
          Text(
            w.cards['it'] ?? '',
            style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton(onPressed: _edit, child: const Text('Modifica')),
          OutlinedButton.icon(
            onPressed: _uploading ? null : _pickAndUploadImage,
            icon: const Icon(Icons.photo_library_outlined, size: 16),
            label: Text(_uploading ? 'Carico...' : 'Immagine'),
          ),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await app.generate(w);
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: Text(
              _busy
                  ? 'Genero...'
                  : (hasCard ? 'Rigenera scheda' : 'Genera scheda'),
            ),
          ),
          if (hasCard)
            FilledButton(
              onPressed: () => app.approve(w, value: !w.approved),
              child: Text(w.approved ? 'Ritira' : 'Approva'),
            ),
        ]),
      ]),
    );
  }
}
