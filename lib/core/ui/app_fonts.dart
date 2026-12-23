/// Écritures que Wt ClearText ne couvre pas, dans les polices utilisées par la webapp.
/// Flutter prend la première qui contient le caractère ; au-delà, les polices du système.
const List<String> kVerseFontFallback = [
  'Wt-ClearTextGeorgian',
  'NotoSerifArmenian',
  'NotoSerifBengali',
  'NotoSerifDevanagari',
  'NotoSerifGujarati',
  'NotoSerifHebrew',
  'NotoSerifKannada',
  'NotoSerifSinhala',
  'Wt-ClearTextJapanese',
  'NotoSans',
];
