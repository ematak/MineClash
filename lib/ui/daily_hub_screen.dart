import 'package:flutter/material.dart';

import '../storage/daily_store.dart';
import 'campaign_progress.dart';
import 'daily_challenge.dart';
import 'game_screen.dart';

/// 7 günlük şerit + giriş hediyesi merkezi.
class DailyHubScreen extends StatefulWidget {
  const DailyHubScreen({
    super.key,
    required this.progress,
    required this.daily,
    this.onToggleTheme,
  });

  final CampaignProgress progress;
  final DailyStore daily;
  final VoidCallback? onToggleTheme;

  @override
  State<DailyHubScreen> createState() => _DailyHubScreenState();
}

class _DailyHubScreenState extends State<DailyHubScreen> {
  @override
  void initState() {
    super.initState();
    widget.daily.addListener(_refresh);
    widget.daily.syncLoginStreak();
  }

  @override
  void dispose() {
    widget.daily.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _claimLogin() async {
    final gold = await widget.daily.claimLoginGift();
    if (!mounted) return;
    if (gold <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bugünkü hediye zaten alındı')),
      );
      return;
    }
    widget.progress.buyGold(gold);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('+$gold\$ giriş hediyesi!')),
    );
  }

  void _playToday() {
    if (widget.daily.isClearedToday()) return;
    final today = DateTime.now();
    final reward = DailyChallenge.goldReward;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          levelNumber: DailyChallenge.levelFor(today),
          seed: DailyChallenge.seedFor(today),
          title: 'Günlük',
          caption: DailyChallenge.dateKey(today),
          onToggleTheme: widget.onToggleTheme,
          progress: widget.progress,
          allowLevelAdvance: false,
          clearGoldOverride: reward,
          onCleared: (_, stars, {clearTime = Duration.zero}) {
            if (stars <= 0 || widget.daily.isClearedToday()) return;
            widget.progress.buyGold(reward);
            widget.daily.markClearedToday();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strip = widget.daily.weekStrip();
    final streak = widget.daily.loginStreak();
    final gift = widget.daily.loginGoldAvailable();
    final claimed = widget.daily.isLoginClaimedToday();
    final cleared = widget.daily.isClearedToday();
    final nextStreakGold = DailyChallenge.loginGoldForStreak(
      (streak + (claimed ? 1 : 0)).clamp(1, DailyChallenge.loginLadder.length),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0B1219),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFFFF3D0),
        title: const Text('Günlük'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _GiftCard(
            streak: streak,
            gold: gift,
            claimed: claimed,
            nextHint: claimed
                ? 'Yarın +$nextStreakGold\$ (zincir bozulmazsa)'
                : 'Zincir günü $streak / ${DailyChallenge.loginLadder.length}',
            onClaim: claimed ? null : _claimLogin,
          ),
          const SizedBox(height: 18),
          const Text(
            'Son 7 gün',
            style: TextStyle(
              color: Color(0xFFE8F0F6),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _WeekStrip(days: strip),
          const SizedBox(height: 22),
          FilledButton(
            key: const ValueKey('daily-hub-play'),
            onPressed: cleared ? null : _playToday,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE2B15A),
              foregroundColor: const Color(0xFF1A1208),
              disabledBackgroundColor: const Color(0xFF3A4550),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              cleared
                  ? 'Bugünkü tahta tamam'
                  : 'Bugünkü tahtayı oyna · +${DailyChallenge.goldReward}\$',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Her gün kısa bir tahta. Üst üste açtıkça giriş hediyesi büyür; '
            'bir gün atlarsan zincir 1. günden başlar.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftCard extends StatelessWidget {
  const _GiftCard({
    required this.streak,
    required this.gold,
    required this.claimed,
    required this.nextHint,
    required this.onClaim,
  });

  final int streak;
  final int gold;
  final bool claimed;
  final String nextHint;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2A16), Color(0xFF1A2430)],
        ),
        border: Border.all(color: const Color(0x66E2B15A)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              claimed ? 'Bugünkü hediye alındı' : 'Günlük giriş hediyesi',
              style: const TextStyle(
                color: Color(0xFFFFF3D0),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              claimed ? 'Seri: $streak gün' : '+$gold\$ · Seri $streak gün',
              style: const TextStyle(
                color: Color(0xFFE2B15A),
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              nextHint,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('daily-claim-login'),
                onPressed: onClaim,
                style: FilledButton.styleFrom(
                  backgroundColor: claimed
                      ? const Color(0xFF2A3540)
                      : const Color(0xFFE2B15A),
                  foregroundColor: claimed
                      ? const Color(0x99FFFFFF)
                      : const Color(0xFF1A1208),
                ),
                child: Text(claimed ? 'Alındı' : 'Hediyeyi al'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.days});

  final List<DailyStripDay> days;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _DayCell(day: days[i])),
        ],
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day});

  final DailyStripDay day;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, mark) = switch (day.kind) {
      DailyDayKind.cleared => (
          const Color(0xFF1F6B4A),
          const Color(0xFFE8FFF4),
          '✓'
        ),
      DailyDayKind.missed => (
          const Color(0xFF2A323A),
          const Color(0x66FFFFFF),
          '·'
        ),
      DailyDayKind.todayOpen => (
          const Color(0xFFE2B15A),
          const Color(0xFF1A1208),
          '!'
        ),
      DailyDayKind.todayDone => (
          const Color(0xFF2E8B63),
          const Color(0xFFE8FFF4),
          '✓'
        ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(
              DailyChallenge.weekdayShort(day.day),
              style: TextStyle(
                color: fg.withValues(alpha: 0.85),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day.day}',
              style: TextStyle(
                color: fg,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              mark,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
