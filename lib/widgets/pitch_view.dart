import 'package:flutter/material.dart';

import '../data/formations.dart';
import '../models/fifa_models.dart';
import '../services/chemistry_service.dart';
import 'fifa_card_widget.dart';

class PitchView extends StatelessWidget {
  const PitchView({
    super.key,
    required this.squad,
    required this.cardsById,
    required this.onSlotTap,
  });

  final Squad squad;
  final Map<String, PlayerCard> cardsById;
  final void Function(int slotIndex, FormationSlot slot) onSlotTap;

  @override
  Widget build(BuildContext context) {
    final formation = Formations.byId(squad.formation);

    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF14532D),
              Color(0xFF166534),
              Color(0xFF15803D),
              Color(0xFF14532D),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                CustomPaint(size: Size(w, h), painter: _PitchLinesPainter()),
                for (var i = 0; i < formation.slots.length; i++)
                  _buildSlot(w, h, i, formation.slots[i]),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlot(double w, double h, int idx, FormationSlot slot) {
    final cardId = idx < squad.starters.length ? squad.starters[idx] : null;
    final card = cardId != null ? cardsById[cardId] : null;
    final slotW = w * 0.165;
    final slotH = slotW * 1.38;

    final fit = card != null
        ? ChemistryService.getPositionFit(card.position, slot.role)
        : PositionFit.exact;
    final fitColor = switch (fit) {
      PositionFit.exact => const Color(0xFF10B981),
      PositionFit.close => const Color(0xFFF59E0B),
      PositionFit.out => const Color(0xFFEF4444),
    };

    return Positioned(
      left: (slot.x / 100.0) * w - slotW / 2,
      top: (slot.y / 100.0) * h - slotH / 2,
      child: GestureDetector(
        onTap: () => onSlotTap(idx, slot),
        child: card != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FifaCardWidget(
                    card: card,
                    width: slotW,
                    compact: true,
                    showStats: false,
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: fitColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      slot.label,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              )
            : Container(
                width: slotW,
                height: slotH * 0.85,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white70, size: 18),
                    Text(
                      slot.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Outer boundary
    canvas.drawRect(Rect.fromLTWH(10, 10, size.width - 20, size.height - 20), line);
    // Halfway line
    canvas.drawLine(
      Offset(10, size.height / 2),
      Offset(size.width - 10, size.height / 2),
      line,
    );
    // Center circle
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.13,
      line,
    );
    // Penalty boxes
    final boxW = size.width * 0.48;
    final boxH = size.height * 0.16;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, 10, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, size.height - 10 - boxH, boxW, boxH),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
