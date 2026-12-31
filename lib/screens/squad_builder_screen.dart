import 'package:flutter/material.dart';

import '../data/formations.dart';
import '../models/fifa_models.dart';
import '../services/chemistry_service.dart';
import '../widgets/fifa_card_widget.dart';
import '../widgets/pitch_view.dart';

class SquadBuilderScreen extends StatelessWidget {
  const SquadBuilderScreen({
    super.key,
    required this.squads,
    required this.activeSquadId,
    required this.cards,
    required this.onSelectSquad,
    required this.onUpdateSquad,
    required this.onCreateSquad,
  });

  final List<Squad> squads;
  final String activeSquadId;
  final List<PlayerCard> cards;
  final void Function(String squadId) onSelectSquad;
  final Future<void> Function(Squad squad) onUpdateSquad;
  final Future<void> Function() onCreateSquad;

  @override
  Widget build(BuildContext context) {
    final activeSquad = squads.firstWhere(
      (s) => s.id == activeSquadId,
      orElse: () => squads.first,
    );
    final cardsById = {for (final c in cards) c.id: c};
    final metrics = ChemistryService.calculateSquadMetrics(activeSquad, cardsById);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        // Squad selector chips
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final sq in squads)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(sq.name),
                    selected: sq.id == activeSquad.id,
                    onSelected: (_) => onSelectSquad(sq.id),
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('فريق جديد'),
                onPressed: onCreateSquad,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Metrics bar
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _metric('OVR', metrics.ovr, const Color(0xFFF59E0B)),
                _metric('ATT', metrics.att, const Color(0xFFEF4444)),
                _metric('MID', metrics.mid, const Color(0xFF10B981)),
                _metric('DEF', metrics.def, const Color(0xFF3B82F6)),
                _metric('CHEM', metrics.chemistry, const Color(0xFFA855F7)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Formation + Tactical style
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: Formations.byId(activeSquad.formation).id,
                decoration: const InputDecoration(
                  labelText: 'التشكيلة',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: [
                  for (final f in Formations.all)
                    DropdownMenuItem(value: f.id, child: Text(f.nameAr, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  onUpdateSquad(activeSquad.copyWith(
                    formation: val,
                    updatedAt: DateTime.now().millisecondsSinceEpoch,
                  ));
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<TacticalStyle>(
                initialValue: activeSquad.tacticalStyle,
                decoration: const InputDecoration(
                  labelText: 'الأسلوب',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: [
                  for (final st in TacticalStyle.values)
                    DropdownMenuItem(value: st, child: Text(st.labelAr, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  onUpdateSquad(activeSquad.copyWith(
                    tacticalStyle: val,
                    updatedAt: DateTime.now().millisecondsSinceEpoch,
                  ));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Pitch View
        PitchView(
          squad: activeSquad,
          cardsById: cardsById,
          onSlotTap: (slotIdx, slot) =>
              _openPlayerPicker(context, activeSquad, slotIdx, slot, isBench: false),
        ),
        const SizedBox(height: 16),

        // Bench
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('دكة البدلاء', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            TextButton.icon(
              onPressed: () {
                onUpdateSquad(activeSquad.copyWith(
                  starters: List.filled(11, null),
                  bench: List.filled(7, null),
                  updatedAt: DateTime.now().millisecondsSinceEpoch,
                ));
              },
              icon: const Icon(Icons.cleaning_services_outlined, size: 16),
              label: const Text('تفريغ التشكيلة'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final id = i < activeSquad.bench.length ? activeSquad.bench[i] : null;
              final card = id != null ? cardsById[id] : null;
              return GestureDetector(
                onTap: () => _openPlayerPicker(
                  context,
                  activeSquad,
                  i,
                  const FormationSlot(
                    slotIndex: 0,
                    role: PlayerPosition.cm,
                    label: 'SUB',
                    x: 0,
                    y: 0,
                  ),
                  isBench: true,
                ),
                child: card != null
                    ? FifaCardWidget(card: card, width: 72, compact: true, showStats: false)
                    : Container(
                        width: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_rounded, color: Colors.white60),
                            Text('بديل', style: TextStyle(fontSize: 11, color: Colors.white60)),
                          ],
                        ),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _metric(String label, int val, Color color) => Column(
        children: [
          Text(
            val > 0 ? '$val' : '--',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
          ),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      );

  Future<void> _openPlayerPicker(
    BuildContext context,
    Squad squad,
    int slotIdx,
    FormationSlot slot, {
    required bool isBench,
  }) async {
    final used = {...squad.starters.whereType<String>(), ...squad.bench.whereType<String>()};
    final sorted = List<PlayerCard>.from(cards)
      ..sort((a, b) {
        if (!isBench) {
          final aFit = ChemistryService.getPositionFit(a.position, slot.role).index;
          final bFit = ChemistryService.getPositionFit(b.position, slot.role).index;
          if (aFit != bFit) return aFit.compareTo(bFit);
        }
        return b.ovr.compareTo(a.ovr);
      });

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBench ? 'اختيار لاعب للبدلاء' : 'اختيار لاعب لمركز ${slot.label}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: () {
                      final next = isBench
                          ? squad.copyWith(
                              bench: List<String?>.from(squad.bench)..[slotIdx] = null,
                              updatedAt: DateTime.now().millisecondsSinceEpoch,
                            )
                          : squad.copyWith(
                              starters: List<String?>.from(squad.starters)..[slotIdx] = null,
                              updatedAt: DateTime.now().millisecondsSinceEpoch,
                            );
                      onUpdateSquad(next);
                      Navigator.pop(ctx);
                    },
                    child: const Text('إزالة اللاعب', style: TextStyle(color: Colors.redAccent)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: sorted.isEmpty
                  ? const Center(child: Text('أضف كروت لاعبين من تبويب "الكروت" أولاً'))
                  : ListView.builder(
                      controller: ctrl,
                      itemCount: sorted.length,
                      itemBuilder: (_, i) {
                        final c = sorted[i];
                        final inUse = used.contains(c.id);
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFF59E0B),
                            child: Text(
                              '${c.ovr}',
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          title: Text(c.displayTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${c.position.code} • ${c.tier.labelAr}${c.club != null ? ' • ${c.club}' : ''}'),
                          trailing: inUse
                              ? const Chip(label: Text('في التشكيلة', style: TextStyle(fontSize: 10)))
                              : null,
                          onTap: () {
                            final newStarters = List<String?>.from(squad.starters);
                            final newBench = List<String?>.from(squad.bench);
                            // Remove duplicate if already placed
                            for (var k = 0; k < newStarters.length; k++) {
                              if (newStarters[k] == c.id) newStarters[k] = null;
                            }
                            for (var k = 0; k < newBench.length; k++) {
                              if (newBench[k] == c.id) newBench[k] = null;
                            }
                            if (isBench) {
                              newBench[slotIdx] = c.id;
                            } else {
                              newStarters[slotIdx] = c.id;
                            }
                            onUpdateSquad(squad.copyWith(
                              starters: newStarters,
                              bench: newBench,
                              updatedAt: DateTime.now().millisecondsSinceEpoch,
                            ));
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
