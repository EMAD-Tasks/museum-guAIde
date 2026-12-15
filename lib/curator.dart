import 'package:flutter/material.dart';
import 'state.dart';
import 'theme.dart';

class CuratorPage extends StatelessWidget {
  const CuratorPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Column(children: [
          const Header(title: 'Pannello curatore', subtitle: 'Rivedi e approva le schede generate'),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                _Metric('${app.approvedCount}/${app.works.length}', 'Schede approvate'),
                const SizedBox(width: 12),
                _Metric('${app.questions.length}', 'Domande dei visitatori'),
              ]),
              const SizedBox(height: 16),
              Text('Opere', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final w in app.works) _WorkTile(w),
              const SizedBox(height: 16),
              Text('Domande dei visitatori', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (app.questions.isEmpty)
                const Text('Ancora nessuna domanda. Compariranno qui quando i visitatori usano l\'assistente.'),
              for (final q in app.questions)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(q.text),
                  subtitle: Text('${q.work} - ${q.lang.toUpperCase()}'),
                  leading: const Icon(Icons.help_outline, color: C.terracotta),
                ),
            ]),
          ),
        ]),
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
            color: Colors.white.withOpacity(.55),
            border: const Border(top: BorderSide(color: C.gold, width: 3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label, style: const TextStyle(fontSize: 12)),
          ]),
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

  Future<void> _edit() async {
    final c = TextEditingController(text: widget.w.catalog);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifica catalogo'),
        content: TextField(controller: c, maxLines: 6),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('Salva')),
        ],
      ),
    );
    if (text != null) app.updateCatalog(widget.w, text);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    final hasCard = w.cards.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.55),
        border: Border.all(color: C.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(w.title, style: Theme.of(context).textTheme.titleMedium)),
          Chip(
            label: Text(w.approved ? 'Approvata' : 'Da rivedere',
                style: const TextStyle(color: Colors.white, fontSize: 12)),
            backgroundColor: w.approved ? C.gold : C.terracotta,
            visualDensity: VisualDensity.compact,
            side: BorderSide.none,
          ),
        ]),
        const SizedBox(height: 6),
        Text(w.catalog, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
        if (hasCard) ...[
          const SizedBox(height: 8),
          Text(w.cards['it'] ?? '', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13)),
        ],
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          OutlinedButton(onPressed: _edit, child: const Text('Modifica catalogo')),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    await app.generate(w);
                    if (mounted) setState(() => _busy = false);
                  },
            child: Text(_busy ? 'Genero...' : (hasCard ? 'Rigenera scheda' : 'Genera scheda')),
          ),
          if (hasCard && !w.approved)
            FilledButton(onPressed: () => app.approve(w), child: const Text('Approva')),
        ]),
      ]),
    );
  }
}
