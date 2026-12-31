import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/fifa_models.dart';

class FifaCardWidget extends StatelessWidget {
  const FifaCardWidget({
    super.key,
    required this.card,
    this.width = 112,
    this.compact = false,
    this.showStats = true,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteToggle,
  });

  final PlayerCard card;
  final double width;
  final bool compact;
  final bool showStats;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;

  LinearGradient _tierGradient(CardTier tier) => switch (tier) {
        CardTier.gold => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6D365), Color(0xFFD4A017), Color(0xFF8C6200)],
          ),
        CardTier.icon => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDFBF7), Color(0xFFE7DFC6), Color(0xFFBBA36A)],
          ),
        CardTier.toty => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFFD97706)],
          ),
        CardTier.totw => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF18181B), Color(0xFF27272A), Color(0xFFCA8A04)],
          ),
        CardTier.hero => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF581C87), Color(0xFF9333EA), Color(0xFFEA580C)],
          ),
        CardTier.silver => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF475569)],
          ),
        CardTier.bronze => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFD6A87C), Color(0xFF9A5B2A), Color(0xFF5C3110)],
          ),
      };

  Color _textColor(CardTier tier) => switch (tier) {
        CardTier.toty || CardTier.totw || CardTier.hero => Colors.white,
        _ => const Color(0xFF1F1600),
      };

  Widget _buildCardImage(String url, Color txt) {
    if (url.startsWith('data:image/')) {
      final comma = url.indexOf(',');
      if (comma != -1) {
        try {
          final Uint8List bytes = base64Decode(url.substring(comma + 1));
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => _portraitBody(txt, false),
          );
        } catch (_) {
          return _portraitBody(txt, false);
        }
      }
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => _portraitBody(txt, false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = width * 1.38;
    final hasImage = card.imageUrl != null && card.imageUrl!.trim().isNotEmpty;
    final txt = _textColor(card.tier);

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: _tierGradient(card.tier),
                borderRadius: BorderRadius.circular(compact ? 10 : 14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45),
                  width: compact ? 1 : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: compact ? 6 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: card.displayMode == CardDisplayMode.fullCard && hasImage
                  ? _buildCardImage(card.imageUrl!, txt)
                  : _portraitBody(txt, hasImage),
            ),
            if (onFavoriteToggle != null && !compact)
              Positioned(
                top: 4,
                right: 4,
                child: InkWell(
                  onTap: onFavoriteToggle,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 16,
                      color: isFavorite ? const Color(0xFFFBBF24) : Colors.white70,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _portraitBody(Color txt, bool hasImage) {
    final s = card.stats;
    return Padding(
      padding: EdgeInsets.all(compact ? 4 : 7),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${card.ovr}',
                    style: TextStyle(
                      color: txt,
                      fontWeight: FontWeight.w900,
                      fontSize: compact ? 12 : 18,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    card.position.code,
                    style: TextStyle(
                      color: txt,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 7.5 : 10,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(compact ? 6 : 8),
                    child: hasImage
                        ? _buildCardImage(card.imageUrl!, txt)
                        : _avatarPlaceholder(txt),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            card.displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: txt,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 8 : 11,
            ),
          ),
          if (showStats && !compact) ...[
            const SizedBox(height: 3),
            Container(height: 1, color: txt.withValues(alpha: 0.25)),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statCol(txt, card.position == PlayerPosition.gk ? 'DIV' : 'PAC', s.pac),
                _statCol(txt, card.position == PlayerPosition.gk ? 'HAN' : 'SHO', s.sho),
                _statCol(txt, card.position == PlayerPosition.gk ? 'KIC' : 'PAS', s.pas),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statCol(txt, card.position == PlayerPosition.gk ? 'REF' : 'DRI', s.dri),
                _statCol(txt, card.position == PlayerPosition.gk ? 'SPD' : 'DEF', s.def),
                _statCol(txt, card.position == PlayerPosition.gk ? 'POS' : 'PHY', s.phy),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _avatarPlaceholder(Color txt) => Container(
        color: Colors.black.withValues(alpha: 0.14),
        child: Icon(
          Icons.person_rounded,
          color: txt.withValues(alpha: 0.65),
          size: compact ? 18 : 30,
        ),
      );

  Widget _statCol(Color txt, String label, int val) => Text(
        '$val $label',
        style: TextStyle(
          color: txt,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        ),
      );
}
