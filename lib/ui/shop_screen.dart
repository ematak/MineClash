import 'package:flutter/material.dart';

import '../ads/ads.dart';
import '../ads/ads_service.dart';
import '../models/perk_offer.dart';
import '../models/pre_game_perk.dart';
import 'campaign_progress.dart';

/// Altın bakiyesi ve satın alınabilir özellikler.
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.progress,
    this.embedded = false,
    this.ads,
  });

  final CampaignProgress progress;
  final bool embedded;
  final AdsService? ads;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  var _adBusy = false;

  AdsService get _ads => widget.ads ?? Ads.instance;

  Future<void> _earnGold(({int ads, int gold}) pack) async {
    if (_adBusy) return;
    setState(() => _adBusy = true);
    try {
      final ok = await _ads.showRewardedTimes(pack.ads);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reklam tamamlanmadı')),
        );
        return;
      }
      widget.progress.buyGold(pack.gold);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+${PerkOffer.money(pack.gold)} eklendi')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reklam açılamadı')),
      );
    } finally {
      if (mounted) setState(() => _adBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final embedded = widget.embedded;
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF070B10),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.85),
                radius: 1.15,
                colors: [Color(0xFF3A2A16), Color(0xFF070B10)],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                children: [
                  Row(
                    children: [
                      if (!embedded)
                        _RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      if (!embedded) const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Mağaza',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xCC121A22),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0x33E2B15A)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFE2B15A),
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                PerkOffer.money(progress.gold),
                                key: const ValueKey('shop-gold'),
                                style: const TextStyle(
                                  color: Color(0xFFE7EEF3),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Altın için reklam izle. Özellikler bu bakiyeyle alınır ve oyunda stoktan kullanılır.',
                    style: TextStyle(
                        color: Color(0xFF93A3AE), fontSize: 13, height: 1.35),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ALTIN AL',
                    style: TextStyle(
                      color: Color(0xFFE2B15A),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final pack in PerkOffer.goldAdPacks) ...[
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FilledButton(
                              key: ValueKey('shop-buy-gold-ads-${pack.ads}'),
                              onPressed: _adBusy ? null : () => _earnGold(pack),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFE2B15A),
                                foregroundColor: const Color(0xFF081018),
                                disabledBackgroundColor:
                                    const Color(0xFF2A3842),
                                disabledForegroundColor:
                                    const Color(0xFF93A3AE),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '${pack.ads} reklam',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    PerkOffer.money(pack.gold),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'ÖNE ÇIKAN',
                    style: TextStyle(
                      color: Color(0xFFE2B15A),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MissileCard(
                    owned: progress.missiles,
                    canBuy: progress.gold >= PerkOffer.missilePrice,
                    onBuy: progress.buyMissile,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Özellikler',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Satın alınan stok oyundaki düğmeden kullanılır.',
                    style: TextStyle(color: Color(0xFF93A3AE), fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  for (final perk in PreGamePerk.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _OfferCard(
                        perk: perk,
                        owned: progress.stockOf(perk),
                        canBuy: progress.gold >= PerkOffer.price(perk),
                        onBuy: () => progress.buy(perk),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.perk,
    required this.owned,
    required this.canBuy,
    required this.onBuy,
  });

  final PreGamePerk perk;
  final int owned;
  final bool canBuy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xE6172029),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF24313B),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_perkIcon(perk), color: const Color(0xFFE7EEF3)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PerkOffer.title(perk),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    PerkOffer.detail(perk),
                    style: const TextStyle(
                      color: Color(0xFF93A3AE),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    owned == 0 ? 'Stokta yok' : 'Stok $owned',
                    key: ValueKey('shop-stock-${perk.name}'),
                    style: const TextStyle(
                      color: Color(0xFFE7EEF3),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: ValueKey('shop-buy-${perk.name}'),
              onPressed: canBuy ? onBuy : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE2B15A),
                foregroundColor: const Color(0xFF081018),
                disabledBackgroundColor: const Color(0xFF2A3842),
                disabledForegroundColor: const Color(0xFF93A3AE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: Text(
                PerkOffer.priceLabel(perk),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissileCard extends StatelessWidget {
  const _MissileCard({
    required this.owned,
    required this.canBuy,
    required this.onBuy,
  });

  final int owned;
  final bool canBuy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2E22), Color(0xFF172029)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x99E2B15A)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33E2B15A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE28A3A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.rocket_launch_rounded,
                color: Color(0xFF1A120F),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    PerkOffer.missileTitle,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${PerkOffer.missileDetail} Her alım +1 stok.',
                    style: const TextStyle(
                      color: Color(0xFF93A3AE),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    owned == 0
                        ? 'Stokta yok · ${PerkOffer.missilePriceLabel}'
                        : 'Stok $owned',
                    key: const ValueKey('shop-stock-mineMissile'),
                    style: const TextStyle(
                      color: Color(0xFFE7EEF3),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('shop-buy-mineMissile'),
              onPressed: canBuy ? onBuy : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE2B15A),
                foregroundColor: const Color(0xFF081018),
                disabledBackgroundColor: const Color(0xFF2A3842),
                disabledForegroundColor: const Color(0xFF93A3AE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                PerkOffer.missilePriceLabel,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xE6172029),
      shape: const CircleBorder(side: BorderSide(color: Color(0x22FFFFFF))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

IconData _perkIcon(PreGamePerk perk) {
  return switch (perk) {
    PreGamePerk.wideOpening => Icons.open_in_full_rounded,
    PreGamePerk.autoScout => Icons.flag_rounded,
  };
}
