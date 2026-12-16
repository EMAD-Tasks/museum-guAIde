import 'package:flutter/material.dart';
import 'auth.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/artwork_image.dart';

class VisitPage extends StatelessWidget {
  const VisitPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) => Column(children: [
            Header(
              title: 'Museo Civico',
              subtitle: 'Scegli un\'opera e scopri la sua storia',
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: app.isCurator ? 'Pannello curatore' : 'Area curatori',
                    icon: Icon(
                      app.isCurator
                          ? Icons.edit_note
                          : Icons.admin_panel_settings_outlined,
                      color: C.cream,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CuratorAccessGate(),
                      ),
                    ),
                  ),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final l in langs.keys)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: ChoiceChip(
                          label: Text(l.toUpperCase()),
                          selected: app.lang == l,
                          selectedColor: C.gold,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => app.setLang(l),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
            if (app.errorMessage != null)
              Container(
                width: double.infinity,
                color: C.terracotta.withValues(alpha: .15),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  app.errorMessage!,
                  style: const TextStyle(color: C.terracotta, fontSize: 12),
                ),
              ),
            Expanded(
              child: app.loading && app.works.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: C.gold))
                  : RefreshIndicator(
                      onRefresh: app.refreshAll,
                      child: app.published.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(24),
                              children: const [
                                SizedBox(height: 60),
                                Center(
                                  child: Text(
                                    'Nessuna scheda pubblicata al momento.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            )
                          : ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                for (final w in app.published) _WorkCard(w),
                              ],
                            ),
                    ),
            ),
          ]),
        ),
      );
}

class _WorkCard extends StatelessWidget {
  const _WorkCard(this.w);
  final Artwork w;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ArtworkPage(w)),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .55),
              border: Border.all(color: C.line),
              borderRadius: BorderRadius.circular(6),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 6, color: C.gold),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                    child: ArtworkImage(
                      artwork: w,
                      width: 84,
                      height: 84,
                      borderRadius: 6,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            '${w.artist}, ${w.year} - ${w.room}',
                            style: const TextStyle(color: C.terracotta, fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            app.cardFor(w),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class ArtworkPage extends StatelessWidget {
  const ArtworkPage(this.w, {super.key});
  final Artwork w;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            backgroundColor: C.burgundy,
            foregroundColor: C.cream,
            title: Text(w.room),
          ),
          body: ListView(padding: const EdgeInsets.all(20), children: [
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => _FullImagePage(w)),
              ),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ArtworkImage(
                  artwork: w,
                  width: double.infinity,
                  height: 240,
                  borderRadius: 8,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(w.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              '${w.artist}, ${w.year}',
              style: const TextStyle(color: C.terracotta, fontSize: 15),
            ),
            const SizedBox(height: 16),
            Text(app.cardFor(w), style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 8),
            const Text(
              'Scheda approvata dal curatore',
              style: TextStyle(
                color: C.gold,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Chiedi all\'assistente'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatPage(w)),
              ),
            ),
          ]),
        ),
      );
}

class _FullImagePage extends StatelessWidget {
  const _FullImagePage(this.w);
  final Artwork w;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: C.cream,
          title: Text(w.title),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4,
            child: ArtworkImage(
              artwork: w,
              borderRadius: 0,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage(this.w, {super.key});
  final Artwork w;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  final _msgs = <(bool, String)>[]; // (è utente, testo)
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(String q) async {
    if (q.trim().isEmpty || _busy) return;
    setState(() {
      _msgs.add((true, q));
      _busy = true;
      _ctrl.clear();
    });
    final a = await app.ask(widget.w, q);
    if (!mounted) return;
    setState(() {
      _msgs.add((false, a));
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: C.burgundy,
          foregroundColor: C.cream,
          title: Text(widget.w.title),
        ),
        body: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (_msgs.isEmpty)
                Wrap(spacing: 8, children: [
                  for (final s in [
                    'Che tecnica è stata usata?',
                    'Perché è importante?',
                    'Chi l\'ha donata?'
                  ])
                    ActionChip(
                      label: Text(s),
                      backgroundColor: C.salmon.withValues(alpha: .35),
                      onPressed: () => _send(s),
                    ),
                ]),
              for (final m in _msgs)
                Align(
                  alignment: m.$1 ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * .8,
                    ),
                    decoration: BoxDecoration(
                      color: m.$1 ? C.burgundy : Colors.white,
                      border: m.$1 ? null : Border.all(color: C.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      m.$2,
                      style: TextStyle(color: m.$1 ? C.cream : C.ink, height: 1.4),
                    ),
                  ),
                ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator(color: C.gold),
                ),
            ]),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    onSubmitted: _send,
                    decoration: InputDecoration(
                      hintText: 'Scrivi la tua domanda',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: C.terracotta),
                  onPressed: () => _send(_ctrl.text),
                  icon: const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ]),
      );
}
