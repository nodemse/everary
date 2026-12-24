/// Écritures que Wt ClearText ne couvre pas, dans les polices utilisées par la webapp.
/// Flutter prend la première qui contient le caractère ; au-delà, les polices du système.
const List<String> kVerseFontFallback = [
  // Wt ClearText n'a pas de lettres arabes : la webapp utilise Noto Naskh Arabic
  'NotoNaskhArabic',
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
