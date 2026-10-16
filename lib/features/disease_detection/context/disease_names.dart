// ============================================================================
// disease_names.dart
// Urdu text for the labels the classifiers show ("Not sure - ...", "Healthy -
// ...", "Possible X - confirm with an expert", plain disease names).
// Disease names come from the Urdu names in disease_weather_rules.json, so a
// new class only needs its name there. Unknown labels are shown unchanged.
// ============================================================================

import 'disease_rules.dart';

const _confirm = 'کسی ماہر سے تصدیق کریں';

/// Fixed classifier wordings that are more than a disease name.
const Map<String, String> _phrasesUr = {
  'Not sure - confirm with an expert': 'یقین نہیں - $_confirm',
  'Healthy - no disease found (check the leaf yourself)':
      'صحت مند - کوئی بیماری نہیں ملی (پتا خود بھی دیکھ لیں)',
  'Healthy - no disease found (check the plant yourself)':
      'صحت مند - کوئی بیماری نہیں ملی (پودا خود بھی دیکھ لیں)',
  'Healthy - no blight found (virus / pest damage is not checked)':
      'صحت مند - جھلساؤ نہیں ملا (وائرس / کیڑوں کا نقصان نہیں جانچا گیا)',
  'Healthy (normal)': 'صحت مند',
  'Possible virus problem - confirm with an expert': 'ممکنہ وائرس کا مسئلہ - $_confirm',
  'Possible pest damage - confirm with an expert': 'ممکنہ کیڑوں کا نقصان - $_confirm',
  'Possible bacterial disease - confirm with an expert': 'ممکنہ بیکٹیریائی بیماری - $_confirm',
  'Possible Leaf Curl (virus or mites) - confirm with an expert':
      'ممکنہ پتا مروڑ (وائرس یا جوئیں) - $_confirm',
  'Possible Nutrient Deficiency (or virus yellowing) - confirm with an expert':
      'ممکنہ غذائی کمی (یا وائرس سے زردی) - $_confirm',
};

/// "Leaf Spot (Sigatoka-type)" / "Leaf_Spot" -> "leaf spot".
String _norm(String s) => s
    .replaceAll(RegExp(r'\([^)]*\)'), '')
    .replaceAll('_', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .toLowerCase();

/// Urdu name of a plain disease label for [crop], or null if not found.
String? _nameUr(String label, Map<String, RuleEntry> crop) {
  final n = _norm(label);
  for (final e in crop.values) {
    final key = _norm(e.key);
    if (n == key || n == _norm(e.nameEn) || n.startsWith('$key ')) return e.nameUr;
  }
  return null;
}

/// Display text for a classifier [label] in [lang] ('en' returns it as-is).
/// [crop] is the crop's entries from DiseaseRules (null while loading).
String diseaseLabel(String label, Map<String, RuleEntry>? crop, String lang) {
  if (lang != 'ur') return label;
  final phrase = _phrasesUr[label];
  if (phrase != null) return phrase;
  if (crop == null) return label;

  const pre = 'Possible ', post = ' - confirm with an expert';
  if (label.startsWith(pre) && label.endsWith(post)) {
    final name = _nameUr(label.substring(pre.length, label.length - post.length), crop);
    return name == null ? label : 'ممکنہ $name - $_confirm';
  }
  return _nameUr(label, crop) ?? label;
}
