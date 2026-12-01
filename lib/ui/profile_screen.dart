import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'player_profile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.profile.displayName,
  );

  @override
  void initState() {
    super.initState();
    widget.profile.refreshRankings();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    await widget.profile.setDisplayName(_name.text);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kullanıcı adı kaydedildi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.profile,
      builder: (context, _) {
        final board = widget.profile.leaderboard();
        final records = widget.profile.records;
        final focusLevel = records.isNotEmpty ? records.last.level : 1;
        final levelBoard = widget.profile.leaderboardForLevel(focusLevel);
        return Scaffold(
          backgroundColor: const Color(0xFF0B1624),
          appBar: AppBar(
            backgroundColor: const Color(0xFF122536),
            foregroundColor: Colors.white,
            title: const Text('Profil & Sıralama'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              const Text(
                'Kullanıcı adı',
                style: TextStyle(
                  color: Color(0xFFB7C6D6),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('profile-name-field'),
                      controller: _name,
                      maxLength: 16,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'[\n\r]')),
                      ],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: const Color(0xFF163054),
                        hintText: 'Adını yaz',
                        hintStyle: const TextStyle(color: Color(0x88FFFFFF)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0x88E2B15A)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0x88E2B15A)),
                        ),
                      ),
                      onSubmitted: (_) => _saveName(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    key: const ValueKey('profile-save-name'),
                    onPressed: _saveName,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE2B15A),
                      foregroundColor: const Color(0xFF2A1A06),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _SectionCard(
                title: widget.profile.syncing
                    ? 'Genel sıralama · güncelleniyor'
                    : 'Genel sıralama',
                child: Column(
                  children: [
                    for (var i = 0; i < board.length; i++)
                      _RankRow(
                        rank: i + 1,
                        entry: board[i],
                        showLevel: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Bölüm $focusLevel sıralaması',
                child: levelBoard.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Bu bölüm için henüz süre yok.',
                          style: TextStyle(color: Color(0xFFB7C6D6)),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < levelBoard.length; i++)
                            _RankRow(
                              rank: i + 1,
                              entry: levelBoard[i],
                              showLevel: false,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Senin bölüm sürelerin',
                child: records.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Henüz rekor yok. Bir bölümü bitirince burada görünür.',
                          style: TextStyle(color: Color(0xFFB7C6D6)),
                        ),
                      )
                    : Column(
                        children: [
                          for (final record in records)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Bölüm ${record.level}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              trailing: Text(
                                formatClearTime(record.seconds),
                                key: ValueKey(
                                  'profile-record-${record.level}',
                                ),
                                style: const TextStyle(
                                  color: Color(0xFFFFD54F),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC122536),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x66E2B15A)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFFFE082),
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.showLevel,
  });

  final int rank;
  final RankEntry entry;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isPlayer
            ? const Color(0x55E2B15A)
            : const Color(0x33182A42),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: entry.isPlayer
              ? const Color(0xFFE2B15A)
              : const Color(0x33FFFFFF),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: TextStyle(
                color: entry.isPlayer
                    ? const Color(0xFFFFF3C4)
                    : const Color(0xFFD5DEE8),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: Text(
              entry.name,
              style: TextStyle(
                color: Colors.white,
                fontWeight:
                    entry.isPlayer ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
          if (showLevel) ...[
            Text(
              'Bölüm ${entry.level}',
              style: const TextStyle(
                color: Color(0xFFB7C6D6),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            formatClearTime(entry.seconds),
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
