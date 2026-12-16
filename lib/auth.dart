import 'package:flutter/material.dart';
import 'curator.dart';
import 'state.dart';
import 'theme.dart';

/// Accesso dedicato ai curatori. I visitatori non vedono il pannello curatore
/// senza autenticarsi.
class CuratorAccessGate extends StatelessWidget {
  const CuratorAccessGate({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) =>
            app.isCurator ? const CuratorPage() : const CuratorLoginPage(),
      );
}

class CuratorLoginPage extends StatefulWidget {
  const CuratorLoginPage({super.key});

  @override
  State<CuratorLoginPage> createState() => _CuratorLoginPageState();
}

class _CuratorLoginPageState extends State<CuratorLoginPage> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit([String? demoEmail, String? demoPass]) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await app.signInCurator(
      demoEmail ?? _emailCtrl.text,
      demoPass ?? _passCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: C.burgundy,
          foregroundColor: C.cream,
          title: const Text('Area curatori'),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .7),
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Accesso riservato',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Accedi con le credenziali da curatore per gestire opere, '
                      'immagini, schede multilingue e domande dei visitatori.',
                      style: TextStyle(color: C.terracotta, fontSize: 13),
                    ),
                    if (!isSupabaseConfigured) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: C.gold.withValues(alpha: .14),
                          border: Border.all(color: C.gold),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Modalità demo attiva: ${app.configStatusHint}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email curatore',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _submit(),
                      icon: const Icon(Icons.lock_open),
                      label: Text(_busy ? 'Accesso in corso...' : 'Accedi'),
                    ),
                    if (!isSupabaseConfigured) ...[
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _submit('curatore@museo.it', 'demo'),
                        child: const Text('Accedi in modalità demo'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
