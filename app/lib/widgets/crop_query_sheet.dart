import 'package:flutter/material.dart';

/// Collects enough context for a crop question before it reaches the assistant.
class CropQuerySheet extends StatefulWidget {
  final String lang;
  const CropQuerySheet({super.key, required this.lang});

  static Future<String?> show(BuildContext context, String lang) =>
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => CropQuerySheet(lang: lang),
      );

  @override
  State<CropQuerySheet> createState() => _CropQuerySheetState();
}

class _CropQuerySheetState extends State<CropQuerySheet> {
  static const _crops = [
    'Cotton',
    'Soybean',
    'Tur (pigeon pea)',
    'Chickpea',
    'Orange',
    'Vegetables',
    'Other'
  ];
  static const _stages = [
    'Sowing / seed',
    'Early growth',
    'Flowering',
    'Fruiting / pod formation',
    'Harvest',
    'Not sure'
  ];
  final _problem = TextEditingController();
  final _place = TextEditingController();
  String? _crop;
  String? _stage;
  bool get _mr => widget.lang == 'mr';

  @override
  void dispose() {
    _problem.dispose();
    _place.dispose();
    super.dispose();
  }

  String _cropLabel(String value) => switch (value) {
        'Cotton' => 'कापूस',
        'Soybean' => 'सोयाबीन',
        'Tur (pigeon pea)' => 'तूर',
        'Chickpea' => 'हरभरा',
        'Orange' => 'संत्रा',
        'Vegetables' => 'भाजीपाला',
        'Other' => 'इतर',
        _ => value,
      };

  String _stageLabel(String value) => switch (value) {
        'Sowing / seed' => 'पेरणी / बियाणे',
        'Early growth' => 'सुरुवातीची वाढ',
        'Flowering' => 'फुलोरा',
        'Fruiting / pod formation' => 'फळ / शेंगा येणे',
        'Harvest' => 'काढणी',
        'Not sure' => 'माहित नाही',
        _ => value,
      };

  void _submit() {
    if (_crop == null || _stage == null || _problem.text.trim().isEmpty) return;
    final crop = _mr ? _cropLabel(_crop!) : _crop!;
    final stage = _mr ? _stageLabel(_stage!) : _stage!;
    final place = _place.text.trim();
    final question = _mr
        ? 'माझे पीक: $crop. अवस्था: $stage. गाव/परिसर: ${place.isEmpty ? 'दिलेला नाही' : place}. समस्या: ${_problem.text.trim()}. नैसर्गिक शेतीमध्ये सुरक्षित मार्गदर्शन द्या. माहिती अपुरी असेल तर प्रश्न विचारा.'
        : 'My crop is $crop. Growth stage: $stage. Village/area: ${place.isEmpty ? 'not provided' : place}. Problem: ${_problem.text.trim()}. Give safe guidance within natural farming and ask for missing information.';
    Navigator.pop(context, question);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottom + 24),
      child: SingleChildScrollView(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_mr ? 'पिकाबद्दल मदत घ्या' : 'Get help for a crop',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(_mr
              ? 'सुरक्षित मार्गदर्शनासाठी थोडी माहिती द्या.'
              : 'Share a few details for safer guidance.'),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
              value: _crop,
              decoration: InputDecoration(labelText: _mr ? 'पीक *' : 'Crop *'),
              items: _crops
                  .map((v) => DropdownMenuItem(
                      value: v, child: Text(_mr ? _cropLabel(v) : v)))
                  .toList(),
              onChanged: (v) => setState(() => _crop = v)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              value: _stage,
              decoration: InputDecoration(
                  labelText: _mr ? 'पिकाची अवस्था *' : 'Crop stage *'),
              items: _stages
                  .map((v) => DropdownMenuItem(
                      value: v, child: Text(_mr ? _stageLabel(v) : v)))
                  .toList(),
              onChanged: (v) => setState(() => _stage = v)),
          const SizedBox(height: 12),
          TextField(
              controller: _problem,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                  labelText:
                      _mr ? 'समस्या किंवा प्रश्न *' : 'Problem or question *',
                  hintText: _mr
                      ? 'उदा. पाने पिवळी पडत आहेत'
                      : 'For example, leaves are turning yellow')),
          const SizedBox(height: 12),
          TextField(
              controller: _place,
              decoration: InputDecoration(
                  labelText: _mr
                      ? 'गाव / परिसर (ऐच्छिक)'
                      : 'Village / area (optional)')),
          const SizedBox(height: 18),
          FilledButton.icon(
              onPressed: _crop != null &&
                      _stage != null &&
                      _problem.text.trim().isNotEmpty
                  ? _submit
                  : null,
              icon: const Icon(Icons.auto_awesome),
              label: Text(_mr ? 'मार्गदर्शन विचारा' : 'Ask for guidance')),
        ],
      )),
    );
  }
}
