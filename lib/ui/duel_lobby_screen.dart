import 'package:flutter/material.dart';
import 'package:mineclash/duel/duel_backend.dart';
import 'package:mineclash/duel/duel_match.dart';
import 'package:mineclash/duel/duel_models.dart';

import 'duel_screen.dart';

/// Oda kurar veya kısa koda katılır. Rakip gelince düello tahtası açılır.
class DuelLobbyScreen extends StatefulWidget {
  const DuelLobbyScreen({
    super.key,
    required this.backend,
    this.embedded = false,
  });

  final DuelBackend backend;
  final bool embedded;

  @override
  State<DuelLobbyScreen> createState() => _DuelLobbyScreenState();
}

class _DuelLobbyScreenState extends State<DuelLobbyScreen> {
  final TextEditingController _code = TextEditingController();
  DuelMatch? _match;
  String? _error;
  var _busy = false;
  var _handedOff = false;

  @override
  void dispose() {
    _match?.removeListener(_onMatch);
    if (!_handedOff) _match?.close();
    _code.dispose();
    super.dispose();
  }

  Future<void> _quick() async {
    await _run(() => DuelMatch.quick(widget.backend));
  }

  Future<void> _host() async {
    await _run(() => DuelMatch.host(widget.backend));
  }

  Future<void> _join() async {
    await _run(() => DuelMatch.join(widget.backend, _code.text));
  }

  Future<void> _run(Future<DuelMatch> Function() open) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final match = await open();
      if (!mounted) {
        await match.close();
        return;
      }
      _match?.removeListener(_onMatch);
      if (!_handedOff) await _match?.close();
      _match = match;
      match.addListener(_onMatch);
      setState(() {});
      _onMatch();
    } on DuelException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Düello açılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onMatch() {
    final match = _match;
    if (!mounted || match == null || _handedOff || !match.isLive) {
      if (mounted) setState(() {});
      return;
    }
    _handedOff = true;
    match.removeListener(_onMatch);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => DuelScreen(match: match),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final match = _match;
    const ink = Color(0xFFE7EEF3);
    const muted = Color(0xFF93A3AE);
    const accent = Color(0xFF7EC8E3);
    const gold = Color(0xFFE2B15A);
    return Scaffold(
      backgroundColor: const Color(0xFF070B10),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.1,
            colors: [Color(0xFF1A3A4A), Color(0xFF070B10)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              Row(
                children: [
                  if (!widget.embedded)
                    Material(
                      color: const Color(0xE6172029),
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: 'Harita',
                        icon: const Icon(Icons.arrow_back_rounded, color: ink),
                      ),
                    ),
                  if (!widget.embedded) const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Düello',
                      style: TextStyle(
                        color: ink,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Sırayla oynanır. Mayına basan kaybeder. Tahta temizlenirse puan kazanır.',
                style: TextStyle(color: muted, fontSize: 13, height: 1.35),
              ),
              const SizedBox(height: 22),
              if (match != null && !match.isLive) ...[
                const Text(
                  'Rakip bekleniyor',
                  style: TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xE6172029),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: accent.withValues(alpha: 0.6)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    child: Column(
                      children: [
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2.6),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          match.setup.code,
                          key: const ValueKey('duel-code'),
                          style: const TextStyle(
                            color: accent,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Rakip aranıyor · istersen bu kodu paylaş.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    key: const ValueKey('duel-quick'),
                    onPressed: _busy ? null : _quick,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: const Color(0xFF081018),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text(
                      'Hemen oyna',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    key: const ValueKey('duel-host'),
                    onPressed: _busy ? null : _host,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ink,
                      side: BorderSide(color: ink.withValues(alpha: 0.35)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Oda kur',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  key: const ValueKey('duel-code-field'),
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Oda kodu ile katıl',
                    labelStyle: const TextStyle(color: muted),
                    filled: true,
                    fillColor: const Color(0xE6172029),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    key: const ValueKey('duel-join'),
                    onPressed: _busy ? null : _join,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gold,
                      side: const BorderSide(color: gold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Katıl',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  key: const ValueKey('duel-error'),
                  style:
                      const TextStyle(color: Color(0xFFFF7468), fontSize: 13),
                ),
              ],
              if (match?.connectionError != null) ...[
                const SizedBox(height: 16),
                Text(
                  match!.connectionError!,
                  style:
                      const TextStyle(color: Color(0xFFFF7468), fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
