enum CropType {
  wheat(
    name: 'Wheat',
    urduName: 'گندم',
    emoji: '🌾',
    modelDesc: 'Wheat: 2 models (alternate main + ours for Tan spot)',
    modelDescUr: 'دو ماڈل مل کر جانچتے ہیں',
  ),
  tomato(
    name: 'Tomato',
    urduName: 'ٹماٹر',
    emoji: '🍅',
    modelDesc: 'Tomato: 2 models (ours main + alternate for Mosaic)',
    modelDescUr: 'دو ماڈل مل کر جانچتے ہیں',
  ),
  cotton(
    name: 'Cotton',
    urduName: 'کپاس',
    emoji: '🌿',
    modelDesc: 'Cotton Disease Model (Quantized • 13 classes)',
    modelDescUr: 'بیماری ماڈل • 13 اقسام',
  ),
  sugarcane(
    name: 'Sugarcane',
    urduName: 'گنا',
    emoji: '🎋',
    modelDesc: 'Sugarcane Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  maize(
    name: 'Maize',
    urduName: 'مکئی',
    emoji: '🌽',
    modelDesc: 'Maize Disease Model (Quantized • 5 classes)',
    modelDescUr: 'بیماری ماڈل • 5 اقسام',
  ),
  potato(
    name: 'Potato',
    urduName: 'آلو',
    emoji: '🥔',
    modelDesc: 'Potato Disease Model (Quantized • 3 classes)',
    modelDescUr: 'بیماری ماڈل • 3 اقسام',
  ),
  apple(
    name: 'Apple',
    urduName: 'سیب',
    emoji: '🍎',
    modelDesc: 'Apple Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  banana(
    name: 'Banana',
    urduName: 'کیلا',
    emoji: '🍌',
    modelDesc: 'Banana Disease Model (Quantized • 3 classes)',
    modelDescUr: 'بیماری ماڈل • 3 اقسام',
  ),
  mango(
    name: 'Mango',
    urduName: 'آم',
    emoji: '🥭',
    modelDesc: 'Mango Disease Model (Quantized • 6 classes)',
    modelDescUr: 'بیماری ماڈل • 6 اقسام',
  ),
  chilli(
    name: 'Chilli',
    urduName: 'مرچ',
    emoji: '🌶️',
    modelDesc: 'Chilli Disease Model (Quantized • 5 classes)',
    modelDescUr: 'بیماری ماڈل • 5 اقسام',
  );

  final String name;
  final String urduName;
  final String emoji;
  final String modelDesc;
  final String modelDescUr;

  const CropType({
    required this.name,
    required this.urduName,
    required this.emoji,
    required this.modelDesc,
    required this.modelDescUr,
  });

  /// Crop name in the app language.
  String label(String lang) => lang == 'ur' ? urduName : name;
}
