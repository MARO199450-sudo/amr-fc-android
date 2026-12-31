import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/fifa_models.dart';
import '../services/chemistry_service.dart';
import '../services/supabase_service.dart';
import '../widgets/fifa_card_widget.dart';

class CardLibraryScreen extends StatefulWidget {
  const CardLibraryScreen({
    super.key,
    required this.clubId,
    required this.cards,
    required this.favoriteIds,
    required this.onToggleFavorite,
    required this.onSaveCard,
    required this.onDeleteCard,
  });

  final String clubId;
  final List<PlayerCard> cards;
  final Set<String> favoriteIds;
  final void Function(String cardId) onToggleFavorite;
  final Future<void> Function(PlayerCard card) onSaveCard;
  final Future<void> Function(String cardId) onDeleteCard;

  @override
  State<CardLibraryScreen> createState() => _CardLibraryScreenState();
}

class _CardLibraryScreenState extends State<CardLibraryScreen> {
  String _search = '';
  PlayerPosition? _filterPos;
  bool _onlyFav = false;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.cards.where((c) {
      if (_onlyFav && !widget.favoriteIds.contains(c.id)) return false;
      if (_filterPos != null && c.position != _filterPos) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        return c.name.toLowerCase().contains(q) ||
            (c.club ?? '').toLowerCase().contains(q) ||
            (c.nationality ?? '').toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث بالاسم أو النادي أو الجنسية...',
                prefixIcon: Icon(Icons.search_rounded),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              children: [
                FilterChip(
                  label: const Text('المفضلة'),
                  selected: _onlyFav,
                  onSelected: (v) => setState(() => _onlyFav = v),
                ),
                const SizedBox(width: 6),
                for (final pos in PlayerPosition.values)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(pos.code),
                      selected: _filterPos == pos,
                      onSelected: (v) => setState(() => _filterPos = v ? pos : null),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد كروت حالياً.\nاضغط + لإضافة كارت لاعب جديد.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 90),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final card = filtered[i];
                      return FifaCardWidget(
                        card: card,
                        width: double.infinity,
                        isFavorite: widget.favoriteIds.contains(card.id),
                        onFavoriteToggle: () => widget.onToggleFavorite(card.id),
                        onTap: () => _openCardEditor(card),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCardEditor(null),
        icon: const Icon(Icons.add_rounded),
        label: const Text('كارت جديد'),
      ),
    );
  }

  Future<void> _openCardEditor(PlayerCard? existing) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CardEditorSheet(
        clubId: widget.clubId,
        existing: existing,
        onSave: widget.onSaveCard,
        onDelete: existing != null ? () => widget.onDeleteCard(existing.id) : null,
      ),
    );
  }
}

class _CardEditorSheet extends StatefulWidget {
  const _CardEditorSheet({
    required this.clubId,
    this.existing,
    required this.onSave,
    this.onDelete,
  });

  final String clubId;
  final PlayerCard? existing;
  final Future<void> Function(PlayerCard card) onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_CardEditorSheet> createState() => _CardEditorSheetState();
}

class _CardEditorSheetState extends State<_CardEditorSheet> {
  static const _uuid = Uuid();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _clubCtrl;
  late final TextEditingController _nationCtrl;
  late int _ovr;
  late PlayerPosition _pos;
  late CardTier _tier;
  late CardDisplayMode _mode;
  late int _pac, _sho, _pas, _dri, _def, _phy;
  String? _imageUrl;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _clubCtrl = TextEditingController(text: e?.club ?? '');
    _nationCtrl = TextEditingController(text: e?.nationality ?? '');
    _ovr = e?.ovr ?? 85;
    _pos = e?.position ?? PlayerPosition.st;
    _tier = e?.tier ?? CardTier.gold;
    _mode = e?.displayMode ?? CardDisplayMode.portrait;
    final st = e?.stats ?? ChemistryService.generateDefaultStats(_pos, _ovr);
    _pac = st.pac;
    _sho = st.sho;
    _pas = st.pas;
    _dri = st.dri;
    _def = st.def;
    _phy = st.phy;
    _imageUrl = e?.imageUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clubCtrl.dispose();
    _nationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 900);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.toLowerCase().endsWith('.png')
          ? 'png'
          : file.name.toLowerCase().endsWith('.webp')
              ? 'webp'
              : 'jpg';
      final url = await SupabaseService.instance
          .uploadCardImage(widget.clubId, bytes, ext: ext);
      setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر رفع الصورة (تأكد من تسجيل الدخول): $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _busy = true);
    try {
      final card = PlayerCard(
        id: widget.existing?.id ?? 'card-${_uuid.v4().substring(0, 12)}',
        name: name,
        ovr: _ovr,
        position: _pos,
        tier: _tier,
        displayMode: _mode,
        imageUrl: _imageUrl,
        club: _clubCtrl.text.trim().isEmpty ? null : _clubCtrl.text.trim(),
        nationality: _nationCtrl.text.trim().isEmpty ? null : _nationCtrl.text.trim(),
        stats: CardStats(
          pac: _pac,
          sho: _sho,
          pas: _pas,
          dri: _dri,
          def: _def,
          phy: _phy,
        ),
        createdAt: widget.existing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      );
      await widget.onSave(card);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGk = _pos == PlayerPosition.gk;
    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.existing == null ? 'إضافة كارت لاعب' : 'تعديل الكارت',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    onPressed: _busy
                        ? null
                        : () async {
                            await widget.onDelete!();
                            if (context.mounted) Navigator.pop(context);
                          },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم اللاعب *'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _clubCtrl,
                    decoration: const InputDecoration(labelText: 'النادي'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nationCtrl,
                    decoration: const InputDecoration(labelText: 'الجنسية'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<PlayerPosition>(
                    initialValue: _pos,
                    decoration: const InputDecoration(labelText: 'المركز'),
                    items: [
                      for (final p in PlayerPosition.values)
                        DropdownMenuItem(value: p, child: Text('${p.code} - ${p.labelAr}')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _pos = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<CardTier>(
                    initialValue: _tier,
                    decoration: const InputDecoration(labelText: 'نوع الكارت'),
                    items: [
                      for (final t in CardTier.values)
                        DropdownMenuItem(value: t, child: Text(t.labelAr)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _tier = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<CardDisplayMode>(
                    segments: const [
                      ButtonSegment(value: CardDisplayMode.portrait, label: Text('بورتريه')),
                      ButtonSegment(value: CardDisplayMode.fullCard, label: Text('كارت كامل')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickAndUploadImage,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(_imageUrl == null ? 'صورة' : 'تغيير'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _slider('التقييم العام OVR', _ovr, 40, 99, (v) => setState(() => _ovr = v)),
            _slider(isGk ? 'DIV' : 'PAC', _pac, 1, 99, (v) => setState(() => _pac = v)),
            _slider(isGk ? 'HAN' : 'SHO', _sho, 1, 99, (v) => setState(() => _sho = v)),
            _slider(isGk ? 'KIC' : 'PAS', _pas, 1, 99, (v) => setState(() => _pas = v)),
            _slider(isGk ? 'REF' : 'DRI', _dri, 1, 99, (v) => setState(() => _dri = v)),
            _slider(isGk ? 'SPD' : 'DEF', _def, 1, 99, (v) => setState(() => _def = v)),
            _slider(isGk ? 'POS' : 'PHY', _phy, 1, 99, (v) => setState(() => _phy = v)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'جاري الحفظ...' : 'حفظ الكارت'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider(String label, int value, int min, int max, ValueChanged<int> onChanged) =>
      Row(
        children: [
          SizedBox(
            width: 80,
            child: Text('$label: $value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ],
      );
}
